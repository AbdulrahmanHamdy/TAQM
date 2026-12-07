import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class StylistScreen extends ConsumerStatefulWidget {
  const StylistScreen({super.key});

  @override
  ConsumerState<StylistScreen> createState() => _StylistScreenState();
}

class _StylistScreenState extends ConsumerState<StylistScreen> {
  final _occasionCtrl = TextEditingController();
  final _prefsCtrl = TextEditingController();
  bool _loading = false;
  bool _savedCurrent = false;
  int _pairingSeed = 0;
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
              count: 1,
            );

        for (final raw in rawOutfits.take(1)) {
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

    final seed = _pairingSeed++;
    final pieces = <GarmentModel>[];
    if (tops.isNotEmpty && bottoms.isNotEmpty) {
      pieces.add(tops[seed % tops.length]);
      pieces.add(bottoms[(seed ~/ mathMax1(tops.length)) % bottoms.length]);
    } else if (onePieces.isNotEmpty) {
      pieces.add(onePieces[seed % onePieces.length]);
    }
    if (shoes.isNotEmpty) pieces.add(shoes[seed % shoes.length]);
    if (outer.isNotEmpty && seed.isOdd) pieces.add(outer[seed % outer.length]);

    return [
      _buildFlatLayOutfit(
        name: isAr ? 'طقم منسق لك' : 'Tailored Look',
        occasion: occasion,
        reason: isAr
            ? 'تنسيق متكامل من قطع دولابك — سجّل دخولك لاستخدام تنسيق Gemini بالذكاء الاصطناعي.'
            : 'Curated pairing from your closet — sign in for Gemini AI styling.',
        weather: weather,
        pieces: pieces,
        isAi: false,
      ),
    ];
  }

  int mathMax1(int v) => v < 1 ? 1 : v;

  Future<void> _saveSuggestion(OutfitModel outfit) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(databaseProvider).saveOutfit(outfit, queueSync: true);
    if (!mounted) return;
    setState(() => _savedCurrent = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.outfitSaved)),
    );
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
                saveLabel: _savedCurrent ? l10n.outfitSaved : l10n.saveOutfit,
                tryAnotherLabel: l10n.tryAnotherOutfit,
                isSaved: _savedCurrent,
                onSave: _savedCurrent ? null : () => _saveSuggestion(outfit),
                onTryAnother: _loading ? null : _generate,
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
  final String? saveLabel;
  final String? tryAnotherLabel;
  final bool isSaved;
  final VoidCallback? onSave;
  final VoidCallback? onTryAnother;
  final VoidCallback onOpenCanvas;
  final ValueChanged<String> onInspectPiece;

  const _FlatLayOutfitCard({
    required this.outfit,
    required this.actionLabel,
    this.saveLabel,
    this.tryAnotherLabel,
    this.isSaved = false,
    this.onSave,
    this.onTryAnother,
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
      showStitchBorder: saveLabel != null,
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
            height: 335,
            interactive: false,
            onSelectItem: (item) => onInspectPiece(item.garmentId),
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
          const SizedBox(height: 12),
          if (saveLabel != null && tryAnotherLabel != null) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onSave,
                    icon: Icon(isSaved ? Icons.check_circle_outline : Icons.bookmark_add_outlined, size: 18),
                    label: Text(saveLabel!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onTryAnother,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(tryAnotherLabel!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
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
