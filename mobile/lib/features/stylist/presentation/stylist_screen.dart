import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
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
  bool _loading = false;
  String? _error;
  List<OutfitModel> _suggestions = [];

  @override
  void dispose() {
    _occasionCtrl.dispose();
    _prefsCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context);
    final closet = ref.read(garmentsStreamProvider).value ?? const [];
    final hasTopBottom = closet.any((g) => g.category == GarmentCategory.tops) &&
        closet.any((g) => g.category == GarmentCategory.bottoms);
    final hasOnePiece = closet.any((g) => g.category == GarmentCategory.onePiece);
    final hasShoes = closet.any((g) => g.category == GarmentCategory.shoes);

    if ((!hasTopBottom && !hasOnePiece) || !hasShoes) {
      setState(() => _error = l10n.needMoreClothesError);
      return;
    }

    final occasion = _occasionCtrl.text.trim().isEmpty
        ? (ref.read(preferencesProvider).locale.languageCode == 'ar' ? 'خروجة يومية' : 'Everyday casual')
        : _occasionCtrl.text.trim();

    setState(() {
      _loading = true;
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
      final byId = {for (final g in closet) g.id: g};

      List<OutfitModel> built = [];
      if (auth.isAuthenticated && online) {
        // Ensure latest local garments are synced so server knows their IDs.
        await ref.read(syncServiceProvider).syncNow().catchError((_) => 0);
        final rawOutfits = await ref.read(apiClientProvider).generateOutfits(
              occasion: occasion,
              weatherSummary: weatherText,
              temperatureC: tempC,
              preferences: _prefsCtrl.text.trim().isEmpty ? null : _prefsCtrl.text.trim(),
              language: isAr ? 'ar' : 'en',
            );

        for (final raw in rawOutfits) {
          final pieces = raw.itemIds.map((id) => byId[id]).whereType<GarmentModel>().toList();
          if (pieces.isEmpty) continue;
          built.add(_buildCanvasOutfit(
            name: raw.name,
            occasion: occasion,
            reason: raw.reason,
            weather: weatherText,
            pieces: pieces,
            isAi: true,
          ));
        }
      } else {
        // Offline smart-pairing fallback strictly from local closet items.
        built = _buildOfflinePairings(closet, occasion, weatherText, isAr);
      }

      if (mounted) {
        setState(() {
          _suggestions = built;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  List<OutfitModel> _buildOfflinePairings(
    List<GarmentModel> closet,
    String occasion,
    String? weather,
    bool isAr,
  ) {
    final tops = closet.where((g) => g.category == GarmentCategory.tops).toList();
    final bottoms = closet.where((g) => g.category == GarmentCategory.bottoms).toList();
    final onePieces = closet.where((g) => g.category == GarmentCategory.onePiece).toList();
    final shoes = closet.where((g) => g.category == GarmentCategory.shoes).toList();
    final outer = closet.where((g) => g.category == GarmentCategory.outerwear).toList();

    final results = <OutfitModel>[];
    for (var i = 0; i < 3; i++) {
      final pieces = <GarmentModel>[];
      if (tops.isNotEmpty && bottoms.isNotEmpty) {
        pieces.add(tops[i % tops.length]);
        pieces.add(bottoms[i % bottoms.length]);
      } else if (onePieces.isNotEmpty) {
        pieces.add(onePieces[i % onePieces.length]);
      }
      if (shoes.isNotEmpty) pieces.add(shoes[i % shoes.length]);
      if (outer.isNotEmpty && i == 1) pieces.add(outer.first);

      results.add(_buildCanvasOutfit(
        name: isAr ? 'طقم مقترح ${i + 1}' : 'Atelier Look ${i + 1}',
        occasion: occasion,
        reason: isAr
            ? 'تنسيق محلي من قطع دولابك — سجّل دخولك لاستخدام تنسيق Gemini بالذكاء الاصطناعي.'
            : 'Offline pairing from your closet — sign in for Gemini AI styling.',
        weather: weather,
        pieces: pieces,
        isAi: false,
      ));
    }
    return results;
  }

  OutfitModel _buildCanvasOutfit({
    required String name,
    required String occasion,
    required String reason,
    String? weather,
    required List<GarmentModel> pieces,
    required bool isAi,
  }) {
    final now = DateTime.now().toUtc();
    final placements = <OutfitItemPlacement>[];
    for (var idx = 0; idx < pieces.length; idx++) {
      final g = pieces[idx];
      final (x, y) = switch (g.category) {
        GarmentCategory.tops => (0.34, 0.14),
        GarmentCategory.onePiece => (0.34, 0.18),
        GarmentCategory.outerwear => (0.58, 0.16),
        GarmentCategory.bottoms => (0.34, 0.48),
        GarmentCategory.shoes => (0.36, 0.76),
        GarmentCategory.accessories => (0.64, 0.50),
      };
      placements.add(OutfitItemPlacement(
        id: const Uuid().v4(),
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: x,
        positionY: y,
        zIndex: idx,
        garment: g,
      ));
    }

    return OutfitModel(
      id: const Uuid().v4(),
      name: name,
      occasion: occasion,
      reason: reason,
      weatherSummary: weather,
      isAiGenerated: isAi,
      items: placements,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
            showStitchBorder: true,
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
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(_loading ? l10n.generatingOutfits : l10n.generateOutfits),
                ),
              ],
            ),
          ),
          if (_suggestions.isNotEmpty) ...[
            const StitchDivider(height: 28, showCenterPin: true),
            for (final outfit in _suggestions) ...[
              _OutfitSuggestionCard(
                outfit: outfit,
                actionLabel: l10n.openCanvas,
                onOpenCanvas: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OutfitCanvasScreen(initialOutfit: outfit),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (savedOutfits.isNotEmpty) ...[
            const StitchDivider(height: 28, showCenterPin: true),
            Text(l10n.totalOutfits, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final saved in savedOutfits) ...[
              _OutfitSuggestionCard(
                outfit: saved,
                actionLabel: l10n.openCanvas,
                onOpenCanvas: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OutfitCanvasScreen(initialOutfit: saved),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _OutfitSuggestionCard extends StatelessWidget {
  final OutfitModel outfit;
  final String actionLabel;
  final VoidCallback onOpenCanvas;

  const _OutfitSuggestionCard({
    required this.outfit,
    required this.actionLabel,
    required this.onOpenCanvas,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PaperPatternCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(outfit.name, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (outfit.isAiGenerated)
                Icon(Icons.auto_awesome_rounded, size: 18, color: cs.tertiary),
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
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: outfit.items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final item = outfit.items[idx];
                final g = item.garment;
                if (g == null) return const SizedBox.shrink();
                return Container(
                  width: 78,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: g.colorValue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outline.withValues(alpha: 0.6)),
                  ),
                  child: GarmentImage(garment: g),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onOpenCanvas,
            icon: const Icon(Icons.dashboard_customize_outlined),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
