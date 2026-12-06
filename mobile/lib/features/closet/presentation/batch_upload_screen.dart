import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

enum BatchItemStatus {
  waiting,
  removingBackground,
  analyzing,
  saving,
  completed,
  failed,
}

class BatchUploadItem {
  final String garmentId;
  final File sourceFile;
  final String fingerprint;
  File? processedFile;
  File? originalFile;
  BatchItemStatus status;
  String? detectedName;
  GarmentCategory? detectedCategory;
  String? errorMessage;

  BatchUploadItem({
    required this.garmentId,
    required this.sourceFile,
    required this.fingerprint,
    this.processedFile,
    this.originalFile,
    this.status = BatchItemStatus.waiting,
    this.detectedName,
    this.detectedCategory,
    this.errorMessage,
  });
}

class BatchUploadScreen extends ConsumerStatefulWidget {
  const BatchUploadScreen({super.key});

  @override
  ConsumerState<BatchUploadScreen> createState() => _BatchUploadScreenState();
}

class _BatchUploadScreenState extends ConsumerState<BatchUploadScreen> {
  final _picker = ImagePicker();
  final List<BatchUploadItem> _items = [];
  final Set<String> _fingerprints = {};
  bool _isRunning = false;
  bool _hasStarted = false;
  static const int _maxConcurrency = 2;

  Future<String> _computeFingerprint(File file) async {
    final bytes = await file.readAsBytes();
    var hash = 0xcbf29ce484222325;
    final step = bytes.length > 8192 ? (bytes.length ~/ 4096) : 1;
    for (var i = 0; i < bytes.length; i += step) {
      hash ^= bytes[i];
      hash = (hash * 0x100000001b3) & 0x7FFFFFFFFFFFFFFF;
    }
    return '${bytes.length}_$hash';
  }

  Future<void> _addFiles(List<XFile> pickedFiles) async {
    if (pickedFiles.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    var duplicateCount = 0;

    for (final xf in pickedFiles) {
      final file = File(xf.path);
      if (!await file.exists()) continue;
      final fp = await _computeFingerprint(file);
      if (_fingerprints.contains(fp)) {
        duplicateCount++;
        continue;
      }
      _fingerprints.add(fp);
      _items.add(
        BatchUploadItem(
          garmentId: const Uuid().v4(),
          sourceFile: file,
          fingerprint: fp,
        ),
      );
    }

    if (mounted) {
      setState(() {});
      if (duplicateCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.duplicateSkipped} ($duplicateCount)')),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final files = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 92);
      await _addFiles(files);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _captureFromCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 92,
      );
      if (file != null) await _addFiles([file]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  void _removeItem(BatchUploadItem item) {
    if (_isRunning) return;
    setState(() {
      _items.remove(item);
      _fingerprints.remove(item.fingerprint);
    });
  }

  Future<void> _startProcessing({bool retryFailedOnly = false}) async {
    if (_isRunning) return;

    final queue = Queue<BatchUploadItem>.from(
      _items.where(
        (it) => retryFailedOnly
            ? it.status == BatchItemStatus.failed
            : it.status == BatchItemStatus.waiting,
      ),
    );
    if (queue.isEmpty) return;

    setState(() {
      _isRunning = true;
      _hasStarted = true;
      for (final item in queue) {
        item.status = BatchItemStatus.waiting;
        item.errorMessage = null;
      }
    });

    final auth = ref.read(authProvider);
    final online = await ref.read(syncServiceProvider).isOnline();
    final api = ref.read(apiClientProvider);
    final bgService = ref.read(backgroundRemovalProvider);
    final db = ref.read(databaseProvider);

    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final item = queue.removeFirst();
        await _processSingleItem(
          item: item,
          isAuthenticated: auth.isAuthenticated,
          isOnline: online,
          api: api,
          bgService: bgService,
          db: db,
        );
      }
    }

    final workerCount = queue.length < _maxConcurrency ? queue.length : _maxConcurrency;
    await Future.wait(List.generate(workerCount, (_) => worker()));

    if (auth.isAuthenticated && online) {
      await ref.read(syncServiceProvider).syncNow().catchError((_) => 0);
    }

    if (mounted) {
      setState(() => _isRunning = false);
    }
  }

  Future<void> _processSingleItem({
    required BatchUploadItem item,
    required bool isAuthenticated,
    required bool isOnline,
    required dynamic api,
    required dynamic bgService,
    required dynamic db,
  }) async {
    try {
      // 1 & 2. Validate & Remove background (produces permanent PNG + original JPG)
      if (mounted) {
        setState(() => item.status = BatchItemStatus.removingBackground);
      }
      if (!await item.sourceFile.exists() || await item.sourceFile.length() == 0) {
        throw Exception('Empty or missing image file');
      }

      final processed = item.processedFile != null &&
              item.originalFile != null &&
              await item.processedFile!.exists()
          ? null
          : await bgService.processGarmentPhoto(item.sourceFile);

      final procFile = processed?.file ?? item.processedFile!;
      final origFile = processed?.originalFile ?? item.originalFile!;
      var colorHex = processed?.dominantColorHex ?? '#8999AC';
      var colorName = processed?.dominantColorName ?? 'Neutral';

      item.processedFile = procFile;
      item.originalFile = origFile;

      // 3, 4 & 5. Extract clean garment (server AI + ML Kit fallback), analyze & upload permanently
      var category = GarmentCategory.tops;
      var subType = 'Piece';
      var pattern = 'Solid';
      var seasons = <String>['AllSeason'];
      var formality = 3;
      var secondaryColors = <String>[];
      var styleTags = <String>[];
      String remoteUrl = '';
      String? origUrl;
      String? procUrl;
      String? thumbUrl;

      if (isAuthenticated && isOnline) {
        if (mounted) {
          setState(() => item.status = BatchItemStatus.analyzing);
        }
        try {
          final extracted = await api.extractCleanGarment(
            originalFile: origFile,
            processedFile: procFile,
            includeAnalysis: true,
          );
          remoteUrl = extracted.imageUrl;
          origUrl = extracted.originalImageUrl;
          procUrl = extracted.processedImageUrl;
          thumbUrl = extracted.thumbnailUrl;
          final GarmentAnalysisResult? analysis = extracted.analysis;
          if (analysis != null) {
            category = analysis.category;
            subType = analysis.subType;
            colorName = analysis.primaryColor;
            colorHex = analysis.primaryColorHex;
            secondaryColors = analysis.secondaryColors;
            pattern = analysis.pattern;
            seasons = analysis.seasons;
            formality = analysis.formality;
            styleTags = analysis.styleTags;
          }
        } catch (_) {
          // Graceful fallback to local color extraction if quota/network hits issue.
        }
      }

      if (mounted) {
        setState(() => item.status = BatchItemStatus.saving);
      }

      if (remoteUrl.isEmpty && isAuthenticated && isOnline) {
        final uploaded = await api.uploadGarmentImagePair(
          processedFile: procFile,
          originalFile: origFile,
        );
        remoteUrl = uploaded.imageUrl;
        origUrl = uploaded.originalImageUrl;
        procUrl = uploaded.processedImageUrl;
        thumbUrl = uploaded.thumbnailUrl;
      }

      final now = DateTime.now().toUtc();
      final garmentName = '$colorName $subType';
      final garment = GarmentModel(
        id: item.garmentId, // stable pre-assigned ID prevents duplicate garments on retry
        name: garmentName,
        category: category,
        subType: subType,
        primaryColor: colorName,
        primaryColorHex: colorHex,
        secondaryColors: secondaryColors,
        pattern: pattern,
        seasons: seasons,
        formality: formality,
        styleTags: styleTags,
        localImagePath: procFile.path,
        originalImagePath: origFile.path,
        remoteImageUrl: remoteUrl,
        originalImageUrl: origUrl,
        processedImageUrl: procUrl,
        thumbnailUrl: thumbUrl,
        createdAt: now,
        updatedAt: now,
      );

      await db.upsertGarment(garment, queueSync: true);

      if (mounted) {
        setState(() {
          item.detectedName = garmentName;
          item.detectedCategory = category;
          item.status = BatchItemStatus.completed;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          item.status = BatchItemStatus.failed;
          item.errorMessage = '$e';
        });
      }
    }
  }

  String _statusLabel(BatchItemStatus status, AppLocalizations l10n) => switch (status) {
        BatchItemStatus.waiting => l10n.statusWaiting,
        BatchItemStatus.removingBackground => l10n.statusRemovingBg,
        BatchItemStatus.analyzing => l10n.statusAnalyzing,
        BatchItemStatus.saving => l10n.statusSaving,
        BatchItemStatus.completed => l10n.statusCompleted,
        BatchItemStatus.failed => l10n.statusFailed,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;

    final completedCount = _items.where((e) => e.status == BatchItemStatus.completed).length;
    final failedCount = _items.where((e) => e.status == BatchItemStatus.failed).length;
    final waitingCount = _items.where((e) => e.status == BatchItemStatus.waiting).length;
    final finishedCount = completedCount + failedCount;
    final progress = _items.isEmpty ? 0.0 : finishedCount / _items.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.batchUploadTitle),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: PaperPatternCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isRunning ? null : _pickFromGallery,
                            icon: const Icon(Icons.photo_library_outlined, size: 19),
                            label: Text(_items.isEmpty ? l10n.pickMultipleGallery : l10n.addMorePhotos),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isRunning ? null : _captureFromCamera,
                            icon: const Icon(Icons.photo_camera_outlined, size: 19),
                            label: Text(l10n.captureMoreCamera),
                          ),
                        ),
                      ],
                    ),
                    if (_hasStarted || _items.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _isRunning || _hasStarted ? progress : 0,
                          minHeight: 6,
                          backgroundColor: cs.secondaryContainer,
                          valueColor: const AlwaysStoppedAnimation(TaqmColors.softBlueAccent),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.batchSummaryStats(completedCount, failedCount),
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            '$finishedCount / ${_items.length}',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(
              child: _items.isEmpty
                  ? EmptyAtelierState(
                      icon: Icons.collections_outlined,
                      title: l10n.pickMultipleGallery,
                      subtitle: l10n.closetEmptySubtitle,
                      actionLabel: l10n.pickMultipleGallery,
                      onAction: _pickFromGallery,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final previewFile = item.processedFile ?? item.sourceFile;
                        final statusColor = switch (item.status) {
                          BatchItemStatus.completed => TaqmColors.sagePositive,
                          BatchItemStatus.failed => cs.error,
                          BatchItemStatus.waiting => cs.onSurfaceVariant,
                          _ => TaqmColors.softBlueAccent,
                        };

                        return PaperPatternCard(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: cs.secondaryContainer.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.all(4),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(previewFile, fit: BoxFit.contain),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.detectedName ?? '#${index + 1}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        if (item.status == BatchItemStatus.removingBackground ||
                                            item.status == BatchItemStatus.analyzing ||
                                            item.status == BatchItemStatus.saving)
                                          Padding(
                                            padding: const EdgeInsetsDirectional.only(end: 6),
                                            child: SizedBox(
                                              width: 12,
                                              height: 12,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: statusColor,
                                              ),
                                            ),
                                          ),
                                        Expanded(
                                          child: Text(
                                            item.errorMessage ?? _statusLabel(item.status, l10n),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(color: statusColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (!_isRunning && item.status != BatchItemStatus.completed)
                                IconButton(
                                  tooltip: l10n.cancel,
                                  icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
                                  onPressed: () => _removeItem(item),
                                )
                              else if (item.status == BatchItemStatus.completed)
                                const Icon(Icons.check_circle_rounded, color: TaqmColors.sagePositive),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (_items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (waitingCount > 0)
                      FilledButton.icon(
                        onPressed: _isRunning ? null : () => _startProcessing(),
                        icon: const Icon(Icons.auto_awesome_outlined),
                        label: Text(l10n.startBatchProcessing(waitingCount)),
                      ),
                    if (!_isRunning && failedCount > 0) ...[
                      if (waitingCount > 0) const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _startProcessing(retryFailedOnly: true),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text('${l10n.retryFailedOnly} ($failedCount)'),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
