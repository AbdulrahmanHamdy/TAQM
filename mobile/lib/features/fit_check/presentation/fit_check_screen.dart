import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/garment_detail_screen.dart';
import 'package:taqm_mobile/features/stylist/presentation/outfit_canvas_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class FitCheckScreen extends ConsumerStatefulWidget {
  const FitCheckScreen({super.key});

  @override
  ConsumerState<FitCheckScreen> createState() => _FitCheckScreenState();
}

class _FitCheckScreenState extends ConsumerState<FitCheckScreen> {
  final _picker = ImagePicker();

  File? _selectedPhoto;
  String? _selectedOccasion = 'Casual';
  bool _analyzing = false;
  int _analysisStage = 0;
  String? _error;

  FitCheckAnalysisResult? _analysis;
  bool _improving = false;
  ImproveOutfitResult? _improveResult;
  final Set<String> _acceptedGarmentIds = {};

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 90);
      if (picked == null) return;
      setState(() {
        _selectedPhoto = File(picked.path);
        _analysis = null;
        _improveResult = null;
        _acceptedGarmentIds.clear();
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = '$e');
      }
    }
  }

  Future<void> _runAnalysis() async {
    if (_selectedPhoto == null) return;
    final auth = ref.read(authProvider);
    final isAr = ref.read(preferencesProvider).locale.languageCode == 'ar';

    if (!auth.isAuthenticated) {
      setState(() {
        _error = isAr
            ? 'سجّل دخولك أولاً لتشغيل فحص الإطلالة عبر الذكاء الاصطناعي.'
            : 'Please sign in to run Fit Check AI analysis.';
      });
      return;
    }

    setState(() {
      _analyzing = true;
      _analysisStage = 0;
      _error = null;
      _analysis = null;
      _improveResult = null;
      _acceptedGarmentIds.clear();
    });

    // Advance calm status step labels smoothly during backend call
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _analyzing) setState(() => _analysisStage = 1);
    });
    Future<void>.delayed(const Duration(milliseconds: 2100), () {
      if (mounted && _analyzing) setState(() => _analysisStage = 2);
    });

    try {
      final res = await ref.read(apiClientProvider).analyzeFitCheck(
            outfitPhoto: _selectedPhoto!,
            occasion: _selectedOccasion ?? 'Casual',
            language: isAr ? 'ar' : 'en',
          );
      if (mounted) {
        setState(() {
          _analysis = res;
          _analyzing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _analyzing = false;
        });
      }
    }
  }

  Future<void> _improveOutfit() async {
    if (_analysis == null) return;
    final isAr = ref.read(preferencesProvider).locale.languageCode == 'ar';
    setState(() {
      _improving = true;
      _error = null;
    });

    try {
      // Ensure latest closet is synced so server compares against actual wardrobe
      await ref.read(syncServiceProvider).syncNow().catchError((_) => 0);

      final res = await ref.read(apiClientProvider).improveOutfitFromCloset(
            occasion: _selectedOccasion ?? 'Casual',
            fitCheckSummary: _analysis!.explanation,
            detectedItems: _analysis!.detectedItems,
            language: isAr ? 'ar' : 'en',
          );

      if (mounted) {
        setState(() {
          _improveResult = res;
          _acceptedGarmentIds
            ..clear()
            ..addAll(res.replacements.map((r) => r.garmentId));
          _improving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _improving = false;
        });
      }
    }
  }

  List<GarmentModel> _buildImprovedGarments(List<GarmentModel> localCloset) {
    if (_improveResult == null) return const [];
    final localById = {for (final g in localCloset) g.id: g};
    final result = <GarmentModel>[];
    final added = <String>{};

    // Accepted replacement pieces take priority
    for (final rep in _improveResult!.replacements) {
      if (_acceptedGarmentIds.contains(rep.garmentId) && added.add(rep.garmentId)) {
        result.add(localById[rep.garmentId] ?? rep.garment);
      }
    }

    // Add complementary base pieces returned by server if not already replaced
    for (final id in _improveResult!.improvedOutfitItemIds) {
      final isSkippedReplacement = _improveResult!.replacements.any((r) => r.garmentId == id) &&
          !_acceptedGarmentIds.contains(id);
      if (isSkippedReplacement) continue;
      final g = localById[id];
      if (g != null && added.add(id)) {
        result.add(g);
      }
    }

    return result;
  }

  Future<void> _saveImprovedOutfit(List<GarmentModel> garments) async {
    final l10n = AppLocalizations.of(context);
    if (garments.isEmpty) return;
    final now = DateTime.now().toUtc();
    final placements = FlatLayLayoutCalculator.arrange(garments);
    final outfit = OutfitModel(
      id: const Uuid().v4(),
      name: '${_selectedOccasion ?? 'Fit Check'} • ${l10n.improvedFlatLay}',
      occasion: _selectedOccasion,
      reason: _improveResult?.summary,
      isAiGenerated: true,
      items: placements,
      createdAt: now,
      updatedAt: now,
    );

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OutfitCanvasScreen(initialOutfit: outfit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final localCloset = ref.watch(garmentsStreamProvider).value ?? const [];

    final occasions = <(String, String)>[
      ('Casual', l10n.occCasual),
      ('Smart Casual', l10n.occSmartCasual),
      ('Formal', l10n.occFormal),
      ('Work', l10n.occWork),
      ('Date', l10n.occDate),
      ('Party', l10n.occParty),
      ('Other', l10n.occOther),
    ];

    final stageText = switch (_analysisStage) {
      0 => l10n.analyzingFitStep1,
      1 => l10n.analyzingFitStep2,
      _ => l10n.analyzingFitStep3,
    };

    final improvedGarments = _buildImprovedGarments(localCloset);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navFitCheck)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 48),
        children: [
          // 1. Introduction & Privacy Assurance
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.fitCheckIntroTitle, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  l10n.fitCheckIntroSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.verified_user_outlined, size: 18, color: TaqmColors.softBlueAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.fitCheckPrivacyBanner,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2 & 3. Camera / Gallery Selection & Photo Preview
          PaperPatternCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_selectedPhoto != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      _selectedPhoto!,
                      height: 290,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  Container(
                    height: 140,
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.style_outlined, size: 48, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _analyzing ? null : () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined, size: 19),
                        label: Text(l10n.takePhoto),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _analyzing ? null : () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 19),
                        label: Text(l10n.chooseFromGallery),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Optional Occasion Selection & Submit
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.occasionOptional, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final occ in occasions)
                      FabricTag(
                        label: occ.$2,
                        selected: _selectedOccasion == occ.$1,
                        onTap: () => setState(() => _selectedOccasion = occ.$1),
                      ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.error)),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: (_selectedPhoto == null || _analyzing) ? null : _runAnalysis,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(l10n.analyzeMyFit),
                ),
              ],
            ),
          ),

          // 5. Calm Analysis Progress Screen / Card
          if (_analyzing) ...[
            const SizedBox(height: 14),
            PaperPatternCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(
                    stageText,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ],

          // 6. Analysis Results (Looking Good vs Could Be Better)
          if (_analysis != null) ...[
            const SizedBox(height: 16),
            _FitCheckResultCard(analysis: _analysis!),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _improving ? null : _improveOutfit,
              icon: _improving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.swap_horiz_rounded),
              label: Text(_improving ? l10n.improvingFromCloset : l10n.improveMyOutfit),
            ),
          ],

          // 7, 8, 9. Wardrobe Improvement Suggestions, Before & After Comparison, & Save
          if (_improveResult != null) ...[
            const SizedBox(height: 16),
            PaperPatternCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.improveMyOutfit, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    _improveResult!.summary,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  if (!_improveResult!.hasSuitableReplacements) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.secondaryContainer.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _improveResult!.noReplacementReason ?? l10n.noSuitableReplacements,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ] else ...[
                    const StitchDivider(height: 22),
                    for (final rep in _improveResult!.replacements) ...[
                      _ReplacementCard(
                        rep: rep,
                        accepted: _acceptedGarmentIds.contains(rep.garmentId),
                        onToggle: (accept) {
                          setState(() {
                            if (accept) {
                              _acceptedGarmentIds.add(rep.garmentId);
                            } else {
                              _acceptedGarmentIds.remove(rep.garmentId);
                            }
                          });
                        },
                        onTapGarment: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => GarmentDetailScreen(garmentId: rep.garmentId),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ),
            ),
            if (improvedGarments.isNotEmpty && _selectedPhoto != null) ...[
              const SizedBox(height: 14),
              PaperPatternCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.beforeAfterTitle, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(l10n.originalLook, style: Theme.of(context).textTheme.labelMedium),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.file(
                                  _selectedPhoto!,
                                  height: 230,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            children: [
                              Text(l10n.improvedFlatLay, style: Theme.of(context).textTheme.labelMedium),
                              const SizedBox(height: 6),
                              FlatLayOutfitView(
                                items: FlatLayLayoutCalculator.arrange(improvedGarments),
                                height: 260,
                                interactive: false,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => _saveImprovedOutfit(improvedGarments),
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: Text(l10n.saveImprovedOutfit),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _FitCheckResultCard extends StatelessWidget {
  final FitCheckAnalysisResult analysis;

  const _FitCheckResultCard({required this.analysis});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final badgeColor = analysis.isLookingGood
        ? TaqmColors.sagePositive
        : TaqmColors.warmSandAmber;

    return PaperPatternCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      analysis.isLookingGood ? Icons.check_circle_outline : Icons.tune_rounded,
                      size: 16,
                      color: badgeColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      analysis.headline,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: badgeColor,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FabricTag(label: l10n.coordinationScoreLabel(analysis.coordinationScore)),
            ],
          ),
          const SizedBox(height: 12),
          Text(analysis.explanation, style: Theme.of(context).textTheme.bodyMedium),
          if (analysis.strongestElements.isNotEmpty) ...[
            const StitchDivider(height: 22),
            Text(l10n.strongestElements, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            for (final el in analysis.strongestElements)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_rounded, size: 17, color: TaqmColors.sagePositive),
                    const SizedBox(width: 8),
                    Expanded(child: Text(el, style: Theme.of(context).textTheme.bodyMedium)),
                  ],
                ),
              ),
          ],
          if (analysis.improvements.isNotEmpty) ...[
            const StitchDivider(height: 22),
            Text(l10n.improvementsTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final imp in analysis.improvements)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(imp.itemOrArea, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(imp.issue, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Text(
                      imp.whyChangingHelps,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      imp.practicalAlternative,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: TaqmColors.softBlueAccent,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
          ],
          if (analysis.stylingTips.isNotEmpty) ...[
            const StitchDivider(height: 20),
            Text(l10n.stylingTipsTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            for (final tip in analysis.stylingTips)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• $tip', style: Theme.of(context).textTheme.bodyMedium),
              ),
          ],
        ],
      ),
    );
  }
}

class _ReplacementCard extends StatelessWidget {
  final WardrobeReplacementSuggestion rep;
  final bool accepted;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTapGarment;

  const _ReplacementCard({
    required this.rep,
    required this.accepted,
    required this.onToggle,
    required this.onTapGarment,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accepted ? TaqmColors.softBlueAccent : cs.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onTapGarment,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(6),
              child: GarmentImage(garment: rep.garment),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rep.garment.name, style: Theme.of(context).textTheme.titleMedium),
                if (rep.replacesItem.isNotEmpty)
                  Text(
                    '⇄ ${rep.replacesItem}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                const SizedBox(height: 4),
                Text(rep.reason, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: Text(l10n.acceptReplacement),
                      selected: accepted,
                      onSelected: (_) => onToggle(true),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(l10n.rejectReplacement),
                      selected: !accepted,
                      onSelected: (_) => onToggle(false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
