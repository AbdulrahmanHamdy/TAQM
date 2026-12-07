import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:taqm_mobile/core/constants/app_config.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/data/services/clothing_studio_service.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

enum _CompareViewMode { split, before, after }

class ClothingStudioScreen extends ConsumerStatefulWidget {
  const ClothingStudioScreen({super.key});

  @override
  ConsumerState<ClothingStudioScreen> createState() => _ClothingStudioScreenState();
}

class _ClothingStudioScreenState extends ConsumerState<ClothingStudioScreen> {
  final _picker = ImagePicker();
  String _selectedItemType = 'T-shirt';
  File? _lastPickedSource;
  StudioDraftResult? _draft;
  bool _isProcessing = false;
  bool _isRecomposing = false;
  bool _isEnhancingCloud = false;
  bool _isSavedCurrentDraft = false;
  StudioStage? _currentStage;
  String? _error;
  String? _cloudNotice;
  StudioCancellationToken? _cancelToken;

  _CompareViewMode _compareMode = _CompareViewMode.split;
  StudioFilterPreset _filter = StudioFilterPreset.studioCrisp;
  StudioBackdropPreset _backdrop = StudioBackdropPreset.transparent;
  bool _includeShadow = true;
  double _splitFraction = 0.5;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  List<(String key, String label, GarmentCategory cat)> _itemTypes(
    AppLocalizations l10n,
    UserGender gender,
  ) {
    final common = [
      ('T-shirt', l10n.studioTypeTshirt, GarmentCategory.tops),
      ('Shirt', l10n.studioTypeShirt, GarmentCategory.tops),
      ('Hoodie', l10n.studioTypeHoodie, GarmentCategory.tops),
      ('Jacket', l10n.studioTypeJacket, GarmentCategory.outerwear),
      ('Pants', l10n.studioTypePants, GarmentCategory.bottoms),
      ('Jeans', l10n.studioTypeJeans, GarmentCategory.bottoms),
      ('Shoes', l10n.studioTypeShoes, GarmentCategory.shoes),
      ('Bag', l10n.studioTypeBag, GarmentCategory.accessories),
      ('Accessory', l10n.studioTypeAccessory, GarmentCategory.accessories),
    ];
    if (gender == UserGender.female) {
      return [
        ('Dress', l10n.studioTypeDress, GarmentCategory.onePiece),
        ('Skirt', l10n.studioTypeSkirt, GarmentCategory.bottoms),
        ...common,
      ];
    }
    return common;
  }

  Future<void> _pickAndProcess(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 95,
      );
      if (picked == null) return;
      final file = File(picked.path);
      _lastPickedSource = file;
      await _runLocalStudio(file);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _runLocalStudio(File sourceFile) async {
    _cancelToken?.cancel();
    final token = StudioCancellationToken();
    _cancelToken = token;

    setState(() {
      _isProcessing = true;
      _error = null;
      _cloudNotice = null;
      _isSavedCurrentDraft = false;
      _currentStage = StudioStage.loadingOriginal;
    });

    try {
      final studio = ref.read(clothingStudioProvider);
      final result = await studio.processPhoto(
        sourceFile: sourceFile,
        cancelToken: token,
        filterPreset: _filter,
        backdropPreset: _backdrop,
        includeShadow: _includeShadow,
        onStage: (stage) {
          if (mounted) {
            setState(() => _currentStage = stage);
          }
        },
      );
      if (!mounted || token.isCanceled) return;
      setState(() {
        _draft = result;
        _isProcessing = false;
        _currentStage = null;
        _compareMode = _CompareViewMode.split;
      });
    } on StudioCancellationException {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _currentStage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _currentStage = null;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _applyComposerOptions({
    StudioFilterPreset? filter,
    StudioBackdropPreset? backdrop,
    bool? includeShadow,
  }) async {
    final nextFilter = filter ?? _filter;
    final nextBackdrop = backdrop ?? _backdrop;
    final nextShadow = includeShadow ?? _includeShadow;

    setState(() {
      _filter = nextFilter;
      _backdrop = nextBackdrop;
      _includeShadow = nextShadow;
    });

    final current = _draft;
    if (current == null || !File(current.rawCutoutPngPath).existsSync()) return;

    setState(() => _isRecomposing = true);
    try {
      final updated = await ref.read(clothingStudioProvider).recompose(
            current: current,
            filterPreset: nextFilter,
            backdropPreset: nextBackdrop,
            includeShadow: nextShadow,
          );
      if (!mounted) return;
      setState(() {
        _draft = updated;
        _isRecomposing = false;
        _isSavedCurrentDraft = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRecomposing = false;
          _error = '$e';
        });
      }
    }
  }

  void _cancelProcessing() {
    _cancelToken?.cancel();
    setState(() {
      _isProcessing = false;
      _currentStage = null;
    });
  }

  Future<void> _retryLast() async {
    if (_lastPickedSource != null && await _lastPickedSource!.exists()) {
      await _runLocalStudio(_lastPickedSource!);
    }
  }

  Future<void> _runOptionalCloudAiEnhance() async {
    final l10n = AppLocalizations.of(context);
    final draft = _draft;
    if (draft == null) return;

    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      setState(() => _cloudNotice = l10n.studioAiProQuotaNote);
      return;
    }

    setState(() {
      _isEnhancingCloud = true;
      _cloudNotice = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final res = await api.extractCleanGarment(
        originalFile: File(draft.originalCopyPath),
        processedFile: File(draft.studioPngPath),
        includeAnalysis: false,
      );

      if (!mounted) return;
      if (res.extractionMethod == 'gemini_image') {
        final imgUrl = AppConfig.resolveImageUrl(res.processedImageUrl);
        final response = await api.dio.get<List<int>>(
          imgUrl,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = Uint8List.fromList(response.data ?? const []);
        if (bytes.isNotEmpty) {
          final appDir = await getApplicationDocumentsDirectory();
          final outPath = p.join(
            appDir.path,
            'studio',
            'studio_${DateTime.now().microsecondsSinceEpoch}_ai.png',
          );
          await File(outPath).writeAsBytes(bytes, flush: true);
          setState(() {
            _draft = draft.copyWith(
              studioPngPath: outPath,
              enhancementMethod: 'gemini_image_studio',
            );
            _isSavedCurrentDraft = false;
            _isEnhancingCloud = false;
          });
          return;
        }
      }

      setState(() {
        _isEnhancingCloud = false;
        _cloudNotice = l10n.studioAiProQuotaNote;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isEnhancingCloud = false;
          _cloudNotice = l10n.studioAiProQuotaNote;
        });
      }
    }
  }

  Future<StudioPhotoModel?> _saveCurrentToGallery({String? linkedGarmentId}) async {
    final l10n = AppLocalizations.of(context);
    final draft = _draft;
    if (draft == null) return null;

    final model = StudioPhotoModel(
      id: const Uuid().v4(),
      itemType: _selectedItemType,
      originalPath: draft.originalCopyPath,
      studioPngPath: draft.studioPngPath,
      dominantColorHex: draft.dominantColorHex,
      dominantColorName: draft.dominantColorName,
      backgroundRemoved: draft.backgroundRemoved,
      enhancementMethod: draft.enhancementMethod,
      garmentId: linkedGarmentId,
      createdAt: DateTime.now().toUtc(),
    );

    await ref.read(databaseProvider).upsertStudioPhoto(model);
    if (mounted) {
      setState(() => _isSavedCurrentDraft = true);
      if (linkedGarmentId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.studioSavedSuccess)),
        );
      }
    }
    return model;
  }

  Future<void> _addToWardrobe({
    required String itemType,
    required String originalPath,
    required String studioPngPath,
    required String colorHex,
    required String colorName,
  }) async {
    final l10n = AppLocalizations.of(context);
    final gender = ref.read(preferencesProvider).gender;
    final matched = _itemTypes(l10n, gender).where((e) => e.$1 == itemType).firstOrNull;
    final category = matched?.$3 ?? GarmentCategory.tops;
    final now = DateTime.now().toUtc();
    final garmentId = const Uuid().v4();

    final garment = GarmentModel(
      id: garmentId,
      name: '$colorName $itemType',
      category: category,
      subType: itemType,
      primaryColor: colorName,
      primaryColorHex: colorHex,
      secondaryColors: const [],
      pattern: 'Solid',
      seasons: const ['AllSeason'],
      formality: 3,
      styleTags: const ['Studio'],
      localImagePath: studioPngPath,
      originalImagePath: originalPath,
      remoteImageUrl: '',
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(databaseProvider).upsertGarment(garment, queueSync: true);
    if (_draft != null && !_isSavedCurrentDraft && _draft!.studioPngPath == studioPngPath) {
      await _saveCurrentToGallery(linkedGarmentId: garmentId);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.studioAddedToCloset)),
      );
    }
  }

  Future<void> _sharePng(String path, String title) async {
    final file = File(path);
    if (!await file.exists()) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'image/png')],
        text: title,
      ),
    );
  }

  Future<void> _deleteSavedPhoto(StudioPhotoModel item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteGarment),
        content: Text(l10n.studioDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.studioCancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.deleteGarment)),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(databaseProvider).deleteStudioPhoto(item.id);
    for (final path in [item.studioPngPath, item.originalPath]) {
      try {
        final f = File(path);
        if (path.contains('studio') && await f.exists()) {
          await f.delete();
        }
      } catch (_) {}
    }
  }

  String _stageText(AppLocalizations l10n, StudioStage? stage) => switch (stage) {
        StudioStage.isolatingSubject => l10n.studioStageIsolating,
        StudioStage.enhancingQuality => l10n.studioStageEnhancing,
        StudioStage.centeringPng || StudioStage.savingResult => l10n.studioStageSaving,
        _ => l10n.studioStageLoading,
      };

  List<(StudioFilterPreset, String)> _filterOptions(AppLocalizations l10n) => [
        (StudioFilterPreset.studioCrisp, l10n.studioFilterStudioCrisp),
        (StudioFilterPreset.natural, l10n.studioFilterNatural),
        (StudioFilterPreset.warmEditorial, l10n.studioFilterWarm),
        (StudioFilterPreset.coolClean, l10n.studioFilterCool),
        (StudioFilterPreset.vibrantColor, l10n.studioFilterVibrant),
        (StudioFilterPreset.softMatte, l10n.studioFilterMatte),
      ];

  List<(StudioBackdropPreset, String)> _backdropOptions(AppLocalizations l10n) => [
        (StudioBackdropPreset.transparent, l10n.studioTransparentBg),
        (StudioBackdropPreset.pureWhite, l10n.studioWhiteBg),
        (StudioBackdropPreset.editorialCream, l10n.studioBackdropCream),
        (StudioBackdropPreset.softStone, l10n.studioBackdropStone),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final gender = ref.watch(preferencesProvider).gender;
    final gallery = ref.watch(studioPhotosStreamProvider).value ?? const [];
    final types = _itemTypes(l10n, gender);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.clothingStudioTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
        children: [
          PaperPatternCard(
            showStitchBorder: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: TaqmColors.softBlueAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_outlined, size: 14, color: TaqmColors.softBlueAccent),
                          const SizedBox(width: 5),
                          Text(
                            l10n.studioFreeOnDeviceBadge,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: TaqmColors.softBlueAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.clothingStudioSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Text(l10n.studioItemTypeLabel, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: types.map((t) {
                      final selected = _selectedItemType == t.$1;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(t.$2),
                          selected: selected,
                          onSelected: _isProcessing ? null : (_) => setState(() => _selectedItemType = t.$1),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isProcessing ? null : () => _pickAndProcess(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 19),
                        label: Text(l10n.takePhoto),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing ? null : () => _pickAndProcess(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 19),
                        label: Text(l10n.chooseFromGallery),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.studioLimitationNote,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),

          if (_isProcessing) ...[
            const SizedBox(height: 14),
            PaperPatternCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _stageText(l10n, _currentStage),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: _cancelProcessing,
                        child: Text(l10n.studioCancel),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(),
                ],
              ),
            ),
          ],

          if (_error != null) ...[
            const SizedBox(height: 14),
            PaperPatternCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded, color: cs.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.error),
                    ),
                  ),
                  if (_lastPickedSource != null)
                    TextButton(
                      onPressed: _retryLast,
                      child: Text(l10n.studioRetry),
                    ),
                ],
              ),
            ),
          ],

          if (_draft != null && !_isProcessing) ...[
            const SizedBox(height: 14),
            PaperPatternCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.beforeAfterTitle, style: Theme.of(context).textTheme.titleMedium),
                      ),
                      if (_isRecomposing)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<_CompareViewMode>(
                    segments: [
                      ButtonSegment(value: _CompareViewMode.before, label: Text(l10n.studioBeforeLabel)),
                      const ButtonSegment(value: _CompareViewMode.split, label: Text('50 / 50')),
                      ButtonSegment(value: _CompareViewMode.after, label: Text(l10n.studioAfterLabel)),
                    ],
                    selected: {_compareMode},
                    onSelectionChanged: (v) => setState(() => _compareMode = v.first),
                  ),
                  const SizedBox(height: 12),
                  _StudioBeforeAfterCanvas(
                    originalFile: File(_draft!.originalCopyPath),
                    studioFile: File(_draft!.studioPngPath),
                    mode: _compareMode,
                    backdrop: _backdrop,
                    splitFraction: _splitFraction,
                    onSplitChanged: (val) => setState(() => _splitFraction = val),
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.studioFilterLabel, style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filterOptions(l10n).map((opt) {
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(opt.$2),
                            selected: _filter == opt.$1,
                            onSelected: _isRecomposing
                                ? null
                                : (_) => _applyComposerOptions(filter: opt.$1),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.studioBackdropLabel, style: Theme.of(context).textTheme.labelMedium),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.studioShadowLabel, style: Theme.of(context).textTheme.labelSmall),
                          Switch.adaptive(
                            value: _includeShadow,
                            onChanged: _isRecomposing
                                ? null
                                : (val) => _applyComposerOptions(includeShadow: val),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _backdropOptions(l10n).map((opt) {
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(opt.$2),
                            selected: _backdrop == opt.$1,
                            onSelected: _isRecomposing
                                ? null
                                : (_) => _applyComposerOptions(backdrop: opt.$1),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _parseColor(_draft!.dominantColorHex),
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.outlineVariant),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_draft!.dominantColorName} • ${_draft!.width}×${_draft!.height} PNG',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                  if (_cloudNotice != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.secondaryContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _cloudNotice!,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSavedCurrentDraft ? null : () => _saveCurrentToGallery(),
                          icon: Icon(
                            _isSavedCurrentDraft ? Icons.check_circle_outline : Icons.save_alt_rounded,
                            size: 18,
                          ),
                          label: Text(l10n.studioSavePng),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addToWardrobe(
                            itemType: _selectedItemType,
                            originalPath: _draft!.originalCopyPath,
                            studioPngPath: _draft!.studioPngPath,
                            colorHex: _draft!.dominantColorHex,
                            colorName: _draft!.dominantColorName,
                          ),
                          icon: const Icon(Icons.checkroom_outlined, size: 18),
                          label: Text(l10n.studioAddToCloset),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _sharePng(_draft!.studioPngPath, _selectedItemType),
                          icon: const Icon(Icons.share_outlined, size: 18),
                          label: Text(l10n.studioExportShare),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _isEnhancingCloud ? null : _runOptionalCloudAiEnhance,
                          icon: _isEnhancingCloud
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.auto_awesome_outlined, size: 18),
                          label: Text(l10n.studioAiProEnhance),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const StitchDivider(height: 28),
          Row(
            children: [
              Expanded(
                child: Text(l10n.studioGalleryTitle, style: Theme.of(context).textTheme.titleMedium),
              ),
              Text('${gallery.length}', style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 10),
          if (gallery.isEmpty)
            PaperPatternCard(
              padding: const EdgeInsets.all(20),
              child: Text(
                l10n.studioGalleryEmpty,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemCount: gallery.length,
              itemBuilder: (ctx, idx) {
                final item = gallery[idx];
                return _SavedStudioCard(
                  item: item,
                  onTap: () {
                    setState(() {
                      _selectedItemType = item.itemType;
                      _draft = StudioDraftResult(
                        originalCopyPath: item.originalPath,
                        rawCutoutPngPath: item.studioPngPath,
                        studioPngPath: item.studioPngPath,
                        backgroundRemoved: item.backgroundRemoved,
                        dominantColorHex: item.dominantColorHex,
                        dominantColorName: item.dominantColorName,
                        enhancementMethod: item.enhancementMethod,
                        width: 1024,
                        height: 1024,
                      );
                      _isSavedCurrentDraft = true;
                    });
                  },
                  onShare: () => _sharePng(item.studioPngPath, item.itemType),
                  onDelete: () => _deleteSavedPhoto(item),
                );
              },
            ),
        ],
      ),
    );
  }

  Color _parseColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length != 6) return TaqmColors.softBlueAccent;
    return Color(int.tryParse('FF$cleaned', radix: 16) ?? 0xFF8999AC);
  }
}

class _StudioBeforeAfterCanvas extends StatelessWidget {
  final File originalFile;
  final File studioFile;
  final _CompareViewMode mode;
  final StudioBackdropPreset backdrop;
  final double splitFraction;
  final ValueChanged<double> onSplitChanged;

  const _StudioBeforeAfterCanvas({
    required this.originalFile,
    required this.studioFile,
    required this.mode,
    required this.backdrop,
    required this.splitFraction,
    required this.onSplitChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 300,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            Widget studioLayer() => Stack(
                  fit: StackFit.expand,
                  children: [
                    if (backdrop == StudioBackdropPreset.pureWhite)
                      const ColoredBox(color: Colors.white)
                    else if (backdrop == StudioBackdropPreset.editorialCream)
                      const ColoredBox(color: Color(0xFFF5F4F0))
                    else if (backdrop == StudioBackdropPreset.softStone)
                      const ColoredBox(color: Color(0xFFEAE8E3))
                    else
                      const CustomPaint(painter: _CheckerboardPainter()),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Image.file(studioFile, key: ValueKey(studioFile.path), fit: BoxFit.contain),
                    ),
                  ],
                );

            Widget originalLayer() => ColoredBox(
                  color: TaqmColors.warmOffWhite,
                  child: Image.file(originalFile, fit: BoxFit.contain),
                );

            if (mode == _CompareViewMode.before) return originalLayer();
            if (mode == _CompareViewMode.after) return studioLayer();

            return GestureDetector(
              onHorizontalDragUpdate: (details) {
                final next = (details.localPosition.dx / width).clamp(0.1, 0.9);
                onSplitChanged(next);
              },
              onTapDown: (details) {
                final next = (details.localPosition.dx / width).clamp(0.1, 0.9);
                onSplitChanged(next);
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  studioLayer(),
                  ClipRect(
                    clipper: _LeftSplitClipper(splitFraction),
                    child: originalLayer(),
                  ),
                  Positioned(
                    left: (width * splitFraction) - 1,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 2,
                      color: TaqmColors.charcoal.withValues(alpha: 0.7),
                    ),
                  ),
                  Positioned(
                    left: (width * splitFraction) - 14,
                    top: 136,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: TaqmColors.charcoal),
                      ),
                      child: const Icon(Icons.compare_arrows_rounded, size: 16),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LeftSplitClipper extends CustomClipper<Rect> {
  final double fraction;
  const _LeftSplitClipper(this.fraction);

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_LeftSplitClipper oldClipper) => oldClipper.fraction != fraction;
}

class _CheckerboardPainter extends CustomPainter {
  const _CheckerboardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 14.0;
    final light = Paint()..color = const Color(0xFFF7F6F3);
    final mid = Paint()..color = const Color(0xFFE7E5DF);
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final odd = ((x ~/ cell) + (y ~/ cell)).isOdd;
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), odd ? mid : light);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SavedStudioCard extends StatelessWidget {
  final StudioPhotoModel item;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _SavedStudioCard({
    required this.item,
    required this.onTap,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pngFile = File(item.studioPngPath);

    return PaperPatternCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const CustomPaint(painter: _CheckerboardPainter()),
                  if (pngFile.existsSync())
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Image.file(pngFile, fit: BoxFit.contain),
                    )
                  else
                    Icon(Icons.image_not_supported_outlined, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.itemType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      item.dominantColorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.share_outlined, size: 18),
                onPressed: onShare,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.delete_outline_rounded, size: 18, color: cs.error),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
