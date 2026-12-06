import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/stylist/presentation/outfit_canvas_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

class WeekPlannerScreen extends ConsumerWidget {
  const WeekPlannerScreen({super.key});

  Future<void> _pickOutfitForDay(
    BuildContext context,
    WidgetRef ref,
    String isoDate,
    List<OutfitModel> outfits,
    AppLocalizations l10n,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.assignOutfit, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (outfits.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(l10n.stylistSubtitle),
              )
            else
              for (final o in outfits)
                ListTile(
                  leading: const Icon(Icons.checkroom_rounded),
                  title: Text(o.name),
                  subtitle: Text(o.occasion ?? ''),
                  onTap: () async {
                    await ref.read(databaseProvider).setOutfitPlannedDate(o.id, isoDate);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final forecastsAsync = ref.watch(weatherForecastProvider);
    final outfits = ref.watch(outfitsStreamProvider).value ?? const [];
    final prefs = ref.watch(preferencesProvider);
    final isAr = prefs.locale.languageCode == 'ar';
    final cs = Theme.of(context).colorScheme;

    final now = DateTime.now();
    final days = List.generate(7, (i) => DateTime(now.year, now.month, now.day).add(Duration(days: i)));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.plannerTitle),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FabricTag(label: isAr ? prefs.city.nameAr : prefs.city.nameEn),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
        children: [
          Text(
            l10n.plannerSubtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < days.length; i++) ...[
            Builder(builder: (context) {
              final day = days[i];
              final iso = DateFormat('yyyy-MM-dd').format(day);
              final dayLabel = DateFormat('EEEE, d MMM', prefs.locale.languageCode).format(day);
              final forecast = forecastsAsync.value?.where((f) =>
                  f.date.year == day.year && f.date.month == day.month && f.date.day == day.day).firstOrNull;
              final assigned = outfits.where((o) => o.plannedDate == iso).firstOrNull;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PaperPatternCard(
                  showStitchBorder: i == 0,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(dayLabel, style: Theme.of(context).textTheme.titleMedium)),
                          if (forecast != null)
                            FabricTag(
                              label:
                                  '${forecast.tempMaxC.round()}° / ${forecast.tempMinC.round()}° • ${forecast.describe(isAr)}',
                            ),
                        ],
                      ),
                      const StitchDivider(height: 16),
                      if (assigned != null) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(assigned.name, style: Theme.of(context).textTheme.bodyMedium),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => OutfitCanvasScreen(initialOutfit: assigned),
                                  ),
                                );
                              },
                              child: Text(l10n.openCanvas),
                            ),
                            TextButton(
                              onPressed: () => ref.read(databaseProvider).setOutfitPlannedDate(assigned.id, null),
                              child: Text(l10n.clearDay),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FlatLayOutfitView(
                          items: assigned.items,
                          height: 168,
                          interactive: false,
                        ),
                      ] else
                        OutlinedButton.icon(
                          onPressed: () => _pickOutfitForDay(context, ref, iso, outfits, l10n),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(l10n.assignOutfit),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
