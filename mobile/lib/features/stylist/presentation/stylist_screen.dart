import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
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

class StylistScreen extends ConsumerStatefulWidget {
  const StylistScreen({super.key});

  @override
  ConsumerState<StylistScreen> createState() => _StylistScreenState();
}

class _StylistScreenState extends ConsumerState<StylistScreen> {
  final _occasionCtrl = TextEditingController();
  final _prefsCtrl = TextEditingController();
  final _lookboardKey = GlobalKey();
  bool _loading = false;
  bool _savedCurrent = false;
  bool _isSharing = false;
  bool _showSavedList = false;
  int _pairingSeed = 0;
  String? _error;
  OutfitModel? _currentOutfit;
  OutfitVisualFilter _visualFilter = OutfitVisualFilter.studioCrisp;
  OutfitStudioBackdrop _backdrop = OutfitStudioBackdrop.studioWall;

  @override
  void dispose() {
    _occasionCtrl.dispose();
    _prefsCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context);
    final closet = ref.read(garmentsStreamProvider).value ??
        await ref.read(garmentsStreamProvider.future).catchError((_) => const <GarmentModel>[]);
    if (!mounted) return;
    final hasTopBottom = closet.any((g) => g.category == GarmentCategory.tops) &&
        closet.any((g) => g.category == GarmentCategory.bottoms);
    final hasOnePiece = closet.any((g) => g.category == GarmentCategory.onePiece);
    final hasShoes = closet.any((g) => g.category == GarmentCategory.shoes);

    if ((!hasTopBottom && !hasOnePiece) || !hasShoes) {
      final gender = ref.read(preferencesProvider).gender;
      setState(() => _error = gender == UserGender.male ? l10n.needMoreClothesMale : l10n.needMoreClothesError);
      return;
    }

    final occasion = _occasionCtrl.text.trim().isEmpty
        ? (ref.read(preferencesProvider).locale.languageCode == 'ar' ? 'خروجة يومية' : 'Everyday casual')
        : _occasionCtrl.text.trim();

    setState(() {
      _loading = true;
      _savedCurrent = false;
      _error = null;
    });

    try {
      final forecasts = ref.read(weatherForecastProvider).value ?? const [];
      final todayWeather = forecasts.isNotEmpty ? forecasts.first : null;
      final isAr = ref.read(preferencesProvider).locale.languageCode == 'ar';
      final weatherText = todayWeather?.describe(isAr);
      final tempC = todayWeather?.tempMaxC;

      final auth = ref.read(authProvider);
      final online = await ref.read(syncServiceProvider).isOnline();
      final pendingCount = ref.read(pendingMutationsCountProvider).value ?? 0;
      final byId = {for (final g in closet) g.id: g};

      OutfitModel? built;
      var aiFallbackUsed = false;

      if (auth.isAuthenticated && online) {
        try {
          if (pendingCount > 0) {
            await ref
                .read(syncServiceProvider)
                .syncNow()
                .timeout(const Duration(seconds: 3))
                .catchError((_) => 0);
          }

          final rawOutfits = await ref
              .read(apiClientProvider)
              .generateOutfits(
                occasion: occasion,
                weatherSummary: weatherText,
                temperatureC: tempC,
                preferences: _prefsCtrl.text.trim().isEmpty ? null : _prefsCtrl.text.trim(),
                language: isAr ? 'ar' : 'en',
                count: 1,
              )
              .timeout(const Duration(seconds: 15));

          for (final raw in rawOutfits.take(1)) {
            final pieces = raw.itemIds.map((id) => byId[id]).whereType<GarmentModel>().toList();
            if (pieces.isEmpty) continue;
            built = _buildFlatLayOutfit(
              name: raw.name,
              occasion: occasion,
              reason: raw.reason,
              weather: weatherText,
              pieces: pieces,
              isAi: true,
            );
            break;
          }
        } catch (_) {
          // Seamless fast local fallback when Gemini is slow, busy, or unavailable.
          aiFallbackUsed = true;
        }
      }

      built ??= _buildOfflinePairing(
        closet,
        occasion,
        weatherText,
        tempC,
        isAr,
        aiFallbackUsed: aiFallbackUsed || !auth.isAuthenticated || !online,
      );

      if (mounted) {
        setState(() {
          _currentOutfit = built;
          _loading = false;
        });
      }
    } catch (_) {
      final isAr = ref.read(preferencesProvider).locale.languageCode == 'ar';
      final fallback = _buildOfflinePairing(closet, occasion, null, null, isAr, aiFallbackUsed: true);
      if (mounted) {
        setState(() {
          _currentOutfit = fallback;
          _loading = false;
        });
      }
    }
  }

  OutfitModel _buildOfflinePairing(
    List<GarmentModel> closet,
    String occasion,
    String? weather,
    double? tempC,
    bool isAr, {
    bool aiFallbackUsed = true,
  }) {
    final tops = closet.where((g) => g.category == GarmentCategory.tops).toList();
    final bottoms = closet.where((g) => g.category == GarmentCategory.bottoms).toList();
    final onePieces = closet.where((g) => g.category == GarmentCategory.onePiece).toList();
    final shoes = closet.where((g) => g.category == GarmentCategory.shoes).toList();
    final outer = closet.where((g) => g.category == GarmentCategory.outerwear).toList();
    final acc = closet.where((g) => g.category == GarmentCategory.accessories).toList();

    final targetFormality = _targetFormality(occasion);
    final coldWeather = tempC != null && tempC < 20;
    final hotWeather = tempC != null && tempC >= 27;

    int scorePiece(GarmentModel g) {
      var s = 0;
      s += 4 - (g.formality - targetFormality).abs();
      if (coldWeather && (g.seasons.contains('Winter') || g.seasons.contains('Autumn'))) s += 3;
      if (hotWeather && (g.seasons.contains('Summer') || g.seasons.contains('Spring'))) s += 3;
      if (g.seasons.contains('AllSeason')) s += 1;
      return s;
    }

    bool isNeutralColor(String name) {
      final low = name.toLowerCase();
      return low.contains('black') ||
          low.contains('white') ||
          low.contains('navy') ||
          low.contains('grey') ||
          low.contains('gray') ||
          low.contains('cream') ||
          low.contains('beige') ||
          low.contains('charcoal') ||
          low.contains('stone') ||
          low.contains('tan');
    }

    int colorHarmonyScore(GarmentModel a, GarmentModel b) {
      if (a.primaryColor.toLowerCase() == b.primaryColor.toLowerCase()) return 1;
      if (isNeutralColor(a.primaryColor) || isNeutralColor(b.primaryColor)) return 4;
      return 2;
    }

    final candidates = <({int score, List<GarmentModel> pieces})>[];

    if (tops.isNotEmpty && bottoms.isNotEmpty) {
      for (final top in tops) {
        for (final bottom in bottoms) {
          final shoe = shoes.isNotEmpty
              ? (List<GarmentModel>.from(shoes)..sort((a, b) => scorePiece(b).compareTo(scorePiece(a)))).first
              : null;
          final list = <GarmentModel>[top, bottom, ?shoe];
          if (outer.isNotEmpty && !hotWeather) {
            final bestOuter = (List<GarmentModel>.from(outer)
                  ..sort((a, b) => (scorePiece(b) + colorHarmonyScore(b, top))
                      .compareTo(scorePiece(a) + colorHarmonyScore(a, top))))
                .first;
            if (coldWeather || (top.formality >= 3 && bestOuter.formality >= 3)) {
              list.add(bestOuter);
            }
          }
          if (acc.isNotEmpty) {
            list.add(acc[_pairingSeed % acc.length]);
          }
          final totalScore = scorePiece(top) + scorePiece(bottom) + colorHarmonyScore(top, bottom);
          candidates.add((score: totalScore, pieces: list));
        }
      }
    }

    if (onePieces.isNotEmpty) {
      for (final op in onePieces) {
        final shoe = shoes.isNotEmpty ? shoes[_pairingSeed % shoes.length] : null;
        final list = <GarmentModel>[op, ?shoe];
        if (acc.isNotEmpty) list.add(acc[_pairingSeed % acc.length]);
        candidates.add((score: scorePiece(op) + 4, pieces: list));
      }
    }

    candidates.sort((a, b) => b.score.compareTo(a.score));
    final poolSize = math.min(candidates.length, 6);
    final seed = _pairingSeed++;
    final chosen = candidates.isNotEmpty ? candidates[seed % math.max(1, poolSize)].pieces : <GarmentModel>[];

    final reasonText = aiFallbackUsed
        ? (isAr
            ? 'تنسيق محلي ذكي وفوري بناءً على ألوان دولابك والطقس ($occasion) بدون انتظار السيرفر.'
            : 'Fast smart local match tuned to your closet palette & weather ($occasion).')
        : (isAr
            ? 'تنسيق متناسق من دولابك لمناسبة $occasion.'
            : 'Curated look from your closet for $occasion.');

    return _buildFlatLayOutfit(
      name: isAr ? 'طقم منسق لك' : 'Tailored Look',
      occasion: occasion,
      reason: reasonText,
      weather: weather,
      pieces: chosen,
      isAi: false,
    );
  }

  int _targetFormality(String occasion) {
    final low = occasion.toLowerCase();
    if (low.contains('formal') || low.contains('wedding') || low.contains('فرح') || low.contains('رسمي')) {
      return 5;
    }
    if (low.contains('office') || low.contains('work') || low.contains('شغل') || low.contains('اجتماع')) {
      return 4;
    }
    return 2;
  }

  OutfitModel _buildFlatLayOutfit({
    required String name,
    required String occasion,
    required String reason,
    String? weather,
    required List<GarmentModel> pieces,
    required bool isAi,
  }) {
    final now = DateTime.now().toUtc();
    return OutfitModel(
      id: const Uuid().v4(),
      name: name,
      occasion: occasion,
      reason: reason,
      weatherSummary: weather,
      isAiGenerated: isAi,
      items: FlatLayLayoutCalculator.arrange(pieces),
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _saveSuggestion(OutfitModel outfit) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(databaseProvider).saveOutfit(outfit, queueSync: true);
    if (!mounted) return;
    setState(() => _savedCurrent = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.outfitSaved)),
    );
  }

  Future<void> _shareLookboard(OutfitModel outfit) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final boundary = _lookboardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final tempDir = await getTemporaryDirectory();
      final outPath = p.join(tempDir.path, 'taqm_outfit_${DateTime.now().millisecondsSinceEpoch}.png');
      await File(outPath).writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(outPath, mimeType: 'image/png')],
          text: outfit.name,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  List<(OutfitVisualFilter, String)> _filterOptions(AppLocalizations l10n) => [
        (OutfitVisualFilter.studioCrisp, l10n.studioFilterStudioCrisp),
        (OutfitVisualFilter.warmEditorial, l10n.studioFilterWarm),
        (OutfitVisualFilter.coolClean, l10n.studioFilterCool),
        (OutfitVisualFilter.highContrast, l10n.studioFilterVibrant),
        (OutfitVisualFilter.natural, l10n.studioFilterNatural),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(garmentsStreamProvider);
    final savedOutfits = ref.watch(outfitsStreamProvider).value ?? const [];
    final forecasts = ref.watch(weatherForecastProvider).value ?? const [];
    final isAr = ref.watch(preferencesProvider).locale.languageCode == 'ar';
    final cs = Theme.of(context).colorScheme;

    final quickOccasions = isAr
        ? ['خروجة قهوة بالليل', 'اجتماع شغل كاجوال', 'الجامعة الصبح', 'مناسبة عائلية']
        : ['Evening coffee', 'Smart-casual office', 'Campus day', 'Family gathering'];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.stylistTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.stylistSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                if (forecasts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FabricTag(
                      label:
                          '${l10n.weatherLabel}: ${forecasts.first.tempMaxC.round()}° / ${forecasts.first.tempMinC.round()}° • ${forecasts.first.describe(isAr)}',
                    ),
                  ),
                TextField(
                  controller: _occasionCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.occasionLabel,
                    hintText: l10n.occasionHint,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final chip in quickOccasions)
                      ActionChip(
                        label: Text(chip, style: Theme.of(context).textTheme.labelSmall),
                        onPressed: () => setState(() => _occasionCtrl.text = chip),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _prefsCtrl,
                  decoration: InputDecoration(labelText: l10n.preferencesLabel),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.error)),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _loading ? null : _generate,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_outlined),
                  label: Text(_loading ? l10n.generatingOutfits : l10n.generateOutfits),
                ),
              ],
            ),
          ),

          if (_currentOutfit != null) ...[
            const StitchDivider(height: 28),
            _SingleOutfitShowcaseCard(
              lookboardKey: _lookboardKey,
              outfit: _currentOutfit!,
              visualFilter: _visualFilter,
              backdrop: _backdrop,
              filterOptions: _filterOptions(l10n),
              filterLabel: l10n.outfitFilterLabel,
              backdropLabels: (
                isAr ? 'استوديو' : 'Studio',
                l10n.studioBackdropCream,
                l10n.studioWhiteBg,
              ),
              saveLabel: _savedCurrent ? l10n.outfitSaved : l10n.outfitLikeSave,
              tryAnotherLabel: l10n.tryAnotherOutfit,
              canvasLabel: l10n.openCanvas,
              shareLabel: l10n.outfitSharePng,
              isSaved: _savedCurrent,
              isSharing: _isSharing,
              onFilterChanged: (f) => setState(() => _visualFilter = f),
              onBackdropChanged: (b) => setState(() => _backdrop = b),
              onSave: _savedCurrent ? null : () => _saveSuggestion(_currentOutfit!),
              onTryAnother: _loading ? null : _generate,
              onShare: () => _shareLookboard(_currentOutfit!),
              onOpenCanvas: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => OutfitCanvasScreen(initialOutfit: _currentOutfit!),
                  ),
                );
              },
              onInspectPiece: (garmentId) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GarmentDetailScreen(garmentId: garmentId),
                  ),
                );
              },
            ),
          ],

          if (savedOutfits.isNotEmpty) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => setState(() => _showSavedList = !_showSavedList),
              icon: Icon(_showSavedList ? Icons.expand_less_rounded : Icons.collections_bookmark_outlined),
              label: Text(l10n.outfitSavedToggle(savedOutfits.length)),
            ),
            if (_showSavedList) ...[
              const SizedBox(height: 12),
              for (final saved in savedOutfits) ...[
                PaperPatternCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(saved.name, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 10),
                      FlatLayOutfitView(
                        items: saved.items,
                        height: 310,
                        visualFilter: _visualFilter,
                        backdrop: _backdrop,
                        onSelectItem: (item) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => GarmentDetailScreen(garmentId: item.garmentId),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => OutfitCanvasScreen(initialOutfit: saved),
                            ),
                          );
                        },
                        icon: const Icon(Icons.tune_rounded),
                        label: Text(l10n.openCanvas),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _SingleOutfitShowcaseCard extends StatelessWidget {
  final GlobalKey lookboardKey;
  final OutfitModel outfit;
  final OutfitVisualFilter visualFilter;
  final OutfitStudioBackdrop backdrop;
  final List<(OutfitVisualFilter, String)> filterOptions;
  final String filterLabel;
  final (String studio, String cream, String white) backdropLabels;
  final String saveLabel;
  final String tryAnotherLabel;
  final String canvasLabel;
  final String shareLabel;
  final bool isSaved;
  final bool isSharing;
  final ValueChanged<OutfitVisualFilter> onFilterChanged;
  final ValueChanged<OutfitStudioBackdrop> onBackdropChanged;
  final VoidCallback? onSave;
  final VoidCallback? onTryAnother;
  final VoidCallback onShare;
  final VoidCallback onOpenCanvas;
  final ValueChanged<String> onInspectPiece;

  const _SingleOutfitShowcaseCard({
    required this.lookboardKey,
    required this.outfit,
    required this.visualFilter,
    required this.backdrop,
    required this.filterOptions,
    required this.filterLabel,
    required this.backdropLabels,
    required this.saveLabel,
    required this.tryAnotherLabel,
    required this.canvasLabel,
    required this.shareLabel,
    required this.isSaved,
    required this.isSharing,
    required this.onFilterChanged,
    required this.onBackdropChanged,
    required this.onSave,
    required this.onTryAnother,
    required this.onShare,
    required this.onOpenCanvas,
    required this.onInspectPiece,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final garments = outfit.items.map((i) => i.garment).whereType<GarmentModel>().toList();
    final arranged = FlatLayLayoutCalculator.arrange(garments);

    return PaperPatternCard(
      showStitchBorder: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(outfit.name, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (outfit.isAiGenerated)
                const Icon(Icons.auto_awesome_outlined, size: 18, color: TaqmColors.softBlueAccent),
            ],
          ),
          if (outfit.reason != null && outfit.reason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              outfit.reason!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 12),
          RepaintBoundary(
            key: lookboardKey,
            child: FlatLayOutfitView(
              items: arranged,
              height: 400,
              interactive: false,
              visualFilter: visualFilter,
              backdrop: backdrop,
              onSelectItem: (item) => onInspectPiece(item.garmentId),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(filterLabel, style: Theme.of(context).textTheme.labelMedium),
              ),
              SegmentedButton<OutfitStudioBackdrop>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStatePropertyAll(Theme.of(context).textTheme.labelSmall),
                ),
                segments: [
                  ButtonSegment(value: OutfitStudioBackdrop.studioWall, label: Text(backdropLabels.$1)),
                  ButtonSegment(value: OutfitStudioBackdrop.warmCream, label: Text(backdropLabels.$2)),
                  ButtonSegment(value: OutfitStudioBackdrop.pureWhite, label: Text(backdropLabels.$3)),
                ],
                selected: {backdrop},
                onSelectionChanged: (s) => onBackdropChanged(s.first),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterOptions.map((opt) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(opt.$2),
                    selected: visualFilter == opt.$1,
                    onSelected: (_) => onFilterChanged(opt.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          if (garments.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: garments.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final g = garments[idx];
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onInspectPiece(g.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: cs.secondaryContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 34,
                            height: 38,
                            child: GarmentImage(garment: g, fit: BoxFit.contain),
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              g.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onSave,
                  icon: Icon(
                    isSaved ? Icons.check_circle_outline : Icons.thumb_up_alt_outlined,
                    size: 18,
                  ),
                  label: Text(saveLabel),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTryAnother,
                  icon: const Icon(Icons.thumb_down_alt_outlined, size: 18),
                  label: Text(tryAnotherLabel),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: isSharing ? null : onShare,
                  icon: isSharing
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share_outlined, size: 18),
                  label: Text(shareLabel),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onOpenCanvas,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(canvasLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
