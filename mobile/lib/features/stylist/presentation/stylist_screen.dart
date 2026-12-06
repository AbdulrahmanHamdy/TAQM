import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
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
          built.add(_buildFlatLayOutfit(
            name: raw.name,
            occasion: occasion,
            reason: raw.reason,
            weather: weatherText,
            pieces: pieces,
            isAi: true,
          ));
        }
      } else {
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

      results.add(_buildFlatLayOutfit(
        name: isAr ? 'طقم مقترح ${i + 1}' : 'Curated Look ${i + 1}',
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
          if (_suggestions.isNotEmpty) ...[
            const StitchDivider(height: 28),
            for (final outfit in _suggestions) ...[
              _FlatLayOutfitCard(
                outfit: outfit,
                actionLabel: l10n.openCanvas,
                onOpenCanvas: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OutfitCanvasScreen(initialOutfit: outfit),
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
              const SizedBox(height: 14),
            ],
          ],
          if (savedOutfits.isNotEmpty) ...[
            const StitchDivider(height: 28),
            Text(l10n.totalOutfits, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final saved in savedOutfits) ...[
              _FlatLayOutfitCard(
                outfit: saved,
                actionLabel: l10n.openCanvas,
                onOpenCanvas: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OutfitCanvasScreen(initialOutfit: saved),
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
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _FlatLayOutfitCard extends StatelessWidget {
  final OutfitModel outfit;
  final String actionLabel;
  final VoidCallback onOpenCanvas;
  final ValueChanged<String> onInspectPiece;

  const _FlatLayOutfitCard({
    required this.outfit,
    required this.actionLabel,
    required this.onOpenCanvas,
    required this.onInspectPiece,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final garments = outfit.items.map((i) => i.garment).whereType<GarmentModel>().toList();
    final arranged = outfit.items.isNotEmpty &&
            outfit.items.every((i) => i.positionX >= 0 && i.positionY >= 0)
        ? outfit.items
        : FlatLayLayoutCalculator.arrange(garments);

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
                Icon(Icons.auto_awesome_outlined, size: 18, color: TaqmColors.softBlueAccent),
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
          FlatLayOutfitView(
            items: arranged,
            height: 225,
            interactive: false,
            onSelectItem: (item) => onInspectPiece(item.garmentId),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onOpenCanvas,
            icon: const Icon(Icons.tune_rounded),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
