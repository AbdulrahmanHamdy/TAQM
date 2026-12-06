import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/constants/app_config.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/batch_upload_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class AddGarmentSheet extends ConsumerStatefulWidget {
  const AddGarmentSheet({super.key});

  @override
  ConsumerState<AddGarmentSheet> createState() => _AddGarmentSheetState();
}

class _AddGarmentSheetState extends ConsumerState<AddGarmentSheet> {
  final _picker = ImagePicker();
  final _nameCtrl = TextEditingController();
  final _subTypeCtrl = TextEditingController(text: 'T-Shirt');
  final _colorCtrl = TextEditingController(text: 'Soft Blue');
  final _patternCtrl = TextEditingController(text: 'Solid');
  final _priceCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  File? _processedFile;
  File? _originalFile;
  String? _preUploadedImageUrl;
  String? _preUploadedOrigUrl;
  String? _preUploadedProcUrl;
  String? _preUploadedThumbUrl;
  String _colorHex = '#8999AC';
  GarmentCategory _category = GarmentCategory.tops;
  Set<String> _seasons = {'AllSeason'};
  int _formality = 3;
  List<String> _secondaryColors = [];
  List<String> _styleTags = [];
  bool _isProcessing = false;
  bool _isSaving = false;
  String _statusText = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subTypeCtrl.dispose();
    _colorCtrl.dispose();
    _patternCtrl.dispose();
    _priceCtrl.dispose();
    _brandCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    final picked = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 92);
    if (picked == null) return;

    setState(() {
      _isProcessing = true;
      _statusText = l10n.removingBackground;
    });

    try {
      final processed = await ref
          .read(backgroundRemovalProvider)
          .processGarmentPhoto(File(picked.path));

      setState(() {
        _processedFile = processed.file;
        _originalFile = processed.originalFile;
        _preUploadedImageUrl = null;
        _preUploadedOrigUrl = null;
        _preUploadedProcUrl = null;
        _preUploadedThumbUrl = null;
        _colorHex = processed.dominantColorHex;
        _colorCtrl.text = processed.dominantColorName;
      });

      final auth = ref.read(authProvider);
      final online = await ref.read(syncServiceProvider).isOnline();
      if (auth.isAuthenticated && online) {
        setState(() => _statusText = l10n.analyzingWithAi);
        try {
          final extracted = await ref.read(apiClientProvider).extractCleanGarment(
                originalFile: processed.originalFile,
                processedFile: processed.file,
                includeAnalysis: true,
              );
          if (mounted) {
            setState(() {
              _preUploadedImageUrl = extracted.imageUrl;
              _preUploadedOrigUrl = extracted.originalImageUrl;
              _preUploadedProcUrl = extracted.processedImageUrl;
              _preUploadedThumbUrl = extracted.thumbnailUrl;
              final analysis = extracted.analysis;
              if (analysis != null) {
                _category = analysis.category;
                _subTypeCtrl.text = analysis.subType;
                _colorCtrl.text = analysis.primaryColor;
                _colorHex = analysis.primaryColorHex;
                _secondaryColors = analysis.secondaryColors;
                _patternCtrl.text = analysis.pattern;
                _seasons = analysis.seasons.toSet();
                _formality = analysis.formality;
                _styleTags = analysis.styleTags;
                if (_nameCtrl.text.trim().isEmpty) {
                  _nameCtrl.text = '${analysis.primaryColor} ${analysis.subType}';
                }
              }
            });
          }
        } catch (_) {
          // Keep local color & manual edit if AI call fails or quota reached.
        }
      }

      if (_nameCtrl.text.trim().isEmpty) {
        _nameCtrl.text = '${_colorCtrl.text} ${_subTypeCtrl.text}';
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusText = '';
        });
      }
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.garmentName)),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      String remoteUrl = _preUploadedImageUrl ?? '';
      String? origUrl = _preUploadedOrigUrl;
      String? procUrl = _preUploadedProcUrl;
      String? thumbUrl = _preUploadedThumbUrl;

      final auth = ref.read(authProvider);
      final online = await ref.read(syncServiceProvider).isOnline();

      // Upload both original & transparent processed PNG pair if not already extracted server-side
      if (remoteUrl.isEmpty && auth.isAuthenticated && online && _processedFile != null) {
        try {
          final uploaded = await ref.read(apiClientProvider).uploadGarmentImagePair(
                processedFile: _processedFile!,
                originalFile: _originalFile,
              );
          remoteUrl = uploaded.imageUrl;
          origUrl = uploaded.originalImageUrl;
          procUrl = uploaded.processedImageUrl;
          thumbUrl = uploaded.thumbnailUrl;
        } catch (_) {
          // SyncService will retry pair upload cleanly from persistent documents path.
        }
      }

      final now = DateTime.now().toUtc();
      final price = double.tryParse(_priceCtrl.text.trim());
      final model = GarmentModel(
        id: const Uuid().v4(),
        name: _nameCtrl.text.trim(),
        category: _category,
        subType: _subTypeCtrl.text.trim().isEmpty ? 'Piece' : _subTypeCtrl.text.trim(),
        primaryColor: _colorCtrl.text.trim().isEmpty ? 'Slate' : _colorCtrl.text.trim(),
        primaryColorHex: _colorHex,
        secondaryColors: _secondaryColors,
        pattern: _patternCtrl.text.trim().isEmpty ? 'Solid' : _patternCtrl.text.trim(),
        seasons: _seasons.isEmpty ? ['AllSeason'] : _seasons.toList(),
        formality: _formality,
        styleTags: _styleTags,
        localImagePath: _processedFile?.path,
        originalImagePath: _originalFile?.path,
        remoteImageUrl: remoteUrl,
        originalImageUrl: origUrl,
        processedImageUrl: procUrl,
        thumbnailUrl: thumbUrl,
        purchasePrice: price,
        brand: _brandCtrl.text.trim().isEmpty ? null : _brandCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        createdAt: now,
        updatedAt: now,
      );

      await ref.read(databaseProvider).upsertGarment(model, queueSync: true);
      if (auth.isAuthenticated) {
        ref.read(syncServiceProvider).syncNow().catchError((_) => 0);
      }

      if (mounted) {
        Navigator.of(context).pop();
        await HangerSaveDialog.show(context, l10n.garmentSaved);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        maxChildSize: 0.96,
        minChildSize: 0.55,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.addPiece, style: Theme.of(context).textTheme.headlineMedium),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const BatchUploadScreen()),
                      );
                    },
                    icon: const Icon(Icons.collections_outlined, size: 18),
                    label: Text(l10n.batchUploadTab),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PaperPatternCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    if (_preUploadedProcUrl != null && _preUploadedProcUrl!.isNotEmpty)
                      Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: CachedNetworkImage(
                          imageUrl: AppConfig.resolveImageUrl(_preUploadedProcUrl!),
                          fit: BoxFit.contain,
                          errorWidget: (_, _, _) => _processedFile != null
                              ? Image.file(_processedFile!, fit: BoxFit.contain)
                              : const SizedBox.shrink(),
                        ),
                      )
                    else if (_processedFile != null)
                      Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Image.file(_processedFile!, fit: BoxFit.contain),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Icon(Icons.checkroom_outlined, size: 54, color: cs.onSurfaceVariant),
                      ),
                    if (_isProcessing) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 6),
                      Text(_statusText, style: Theme.of(context).textTheme.labelMedium),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing ? null : () => _pickAndAnalyze(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: Text(l10n.takePhoto),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing ? null : () => _pickAndAnalyze(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(l10n.chooseFromGallery),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: l10n.garmentName),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<GarmentCategory>(
                initialValue: _category,
                decoration: InputDecoration(labelText: l10n.category),
                items: [
                  for (final cat in GarmentCategory.values)
                    DropdownMenuItem(value: cat, child: Text(cat.localizedLabel(l10n))),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _subTypeCtrl,
                      decoration: InputDecoration(labelText: l10n.subType),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _colorCtrl,
                      decoration: InputDecoration(labelText: l10n.primaryColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _patternCtrl,
                      decoration: InputDecoration(labelText: l10n.pattern),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.purchasePrice),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(l10n.seasons, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in {
                    'Spring': l10n.seasonSpring,
                    'Summer': l10n.seasonSummer,
                    'Autumn': l10n.seasonAutumn,
                    'Winter': l10n.seasonWinter,
                    'AllSeason': l10n.seasonAll,
                  }.entries)
                    FilterChip(
                      label: Text(entry.value),
                      selected: _seasons.contains(entry.key),
                      onSelected: (sel) {
                        setState(() {
                          if (sel) {
                            _seasons.add(entry.key);
                          } else if (_seasons.length > 1) {
                            _seasons.remove(entry.key);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('${l10n.formality}: $_formality / 5', style: Theme.of(context).textTheme.labelMedium),
                  Expanded(
                    child: Slider(
                      value: _formality.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      onChanged: (v) => setState(() => _formality = v.round()),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _brandCtrl,
                decoration: InputDecoration(labelText: l10n.brand),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.notes),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: (_isProcessing || _isSaving) ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(l10n.saveGarment),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
