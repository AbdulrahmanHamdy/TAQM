import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class DiaryStatsScreen extends ConsumerStatefulWidget {
  const DiaryStatsScreen({super.key});

  @override
  ConsumerState<DiaryStatsScreen> createState() => _DiaryStatsScreenState();
}

class _DiaryStatsScreenState extends ConsumerState<DiaryStatsScreen> {
  int _tab = 0;

  Future<void> _logWearDialog() async {
    final l10n = AppLocalizations.of(context);
    final garments = ref.read(garmentsStreamProvider).value ?? const [];
    final outfits = ref.read(outfitsStreamProvider).value ?? const [];
    if (garments.isEmpty && outfits.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.logWornToday, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final o in outfits)
              ListTile(
                leading: const Icon(Icons.checkroom_rounded),
                title: Text(o.name),
                subtitle: Text(o.occasion ?? ''),
                onTap: () async {
                  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                  await ref.read(databaseProvider).addWearLog(
                        WearLogModel(
                          id: const Uuid().v4(),
                          outfitId: o.id,
                          outfitName: o.name,
                          wornDate: today,
                          createdAt: DateTime.now().toUtc(),
                        ),
                        garmentIds: o.items.map((i) => i.garmentId).toList(),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            const StitchDivider(),
            for (final g in garments)
              ListTile(
                leading: SizedBox(width: 40, height: 40, child: GarmentImage(garment: g)),
                title: Text(g.name),
                subtitle: Text(g.category.localizedLabel(l10n)),
                onTap: () async {
                  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                  await ref.read(databaseProvider).addWearLog(
                        WearLogModel(
                          id: const Uuid().v4(),
                          garmentId: g.id,
                          garmentName: g.name,
                          wornDate: today,
                          createdAt: DateTime.now().toUtc(),
                        ),
                        garmentIds: [g.id],
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final garments = ref.watch(garmentsStreamProvider).value ?? const [];
    final outfits = ref.watch(outfitsStreamProvider).value ?? const [];
    final logs = ref.watch(wearLogsStreamProvider).value ?? const [];
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.diaryTitle)),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _logWearDialog,
              icon: const Icon(Icons.add_task_rounded),
              label: Text(l10n.logWornToday),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 0, label: Text(l10n.tabDiary)),
                ButtonSegment(value: 1, label: Text(l10n.tabStats)),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? _DiaryList(logs: logs, l10n: l10n)
                : _StatsView(garments: garments, outfits: outfits, logs: logs, l10n: l10n, cs: cs),
          ),
        ],
      ),
    );
  }
}

class _DiaryList extends StatelessWidget {
  final List<WearLogModel> logs;
  final AppLocalizations l10n;

  const _DiaryList({required this.logs, required this.l10n});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return EmptyAtelierState(
        icon: Icons.menu_book_rounded,
        title: l10n.tabDiary,
        subtitle: l10n.loggedTodaySuccess,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: logs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final log = logs[idx];
        return PaperPatternCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              FabricTag(label: log.wornDate),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.outfitName ?? log.garmentName ?? l10n.appTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (log.notes != null && log.notes!.isNotEmpty)
                      Text(log.notes!, style: Theme.of(context).textTheme.labelMedium),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatsView extends StatelessWidget {
  final List<GarmentModel> garments;
  final List<OutfitModel> outfits;
  final List<WearLogModel> logs;
  final AppLocalizations l10n;
  final ColorScheme cs;

  const _StatsView({
    required this.garments,
    required this.outfits,
    required this.logs,
    required this.l10n,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final cutoff = DateTime.now().toUtc().subtract(const Duration(days: 30));
    final unworn = garments.where((g) => (g.lastWornAt ?? g.createdAt).isBefore(cutoff)).toList();
    final mostWorn = garments.where((g) => g.wearCount > 0).toList()
      ..sort((a, b) => b.wearCount.compareTo(a.wearCount));
    final withPrice = garments.where((g) => (g.purchasePrice ?? 0) > 0).toList()
      ..sort((a, b) => (a.purchasePrice! / (a.wearCount > 0 ? a.wearCount : 1))
          .compareTo(b.purchasePrice! / (b.wearCount > 0 ? b.wearCount : 1)));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        Row(
          children: [
            Expanded(child: _MetricTile(label: l10n.totalPieces, value: '${garments.length}')),
            const SizedBox(width: 8),
            Expanded(child: _MetricTile(label: l10n.totalOutfits, value: '${outfits.length}')),
            const SizedBox(width: 8),
            Expanded(child: _MetricTile(label: l10n.totalLogs, value: '${logs.length}')),
          ],
        ),
        const StitchDivider(height: 26, showCenterPin: true),
        Text('${l10n.unworn30Days} (${unworn.length})', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (unworn.isNotEmpty)
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: unworn.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final g = unworn[idx];
                return SizedBox(
                  width: 96,
                  child: PaperPatternCard(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Expanded(child: GarmentImage(garment: g)),
                        const SizedBox(height: 4),
                        Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 18),
        Text(l10n.wearsByCategory, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        PaperPatternCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              for (final cat in GarmentCategory.values) ...[
                Builder(builder: (context) {
                  final catPieces = garments.where((g) => g.category == cat).toList();
                  final wears = catPieces.fold<int>(0, (s, g) => s + g.wearCount);
                  final maxWears = garments.fold<int>(1, (s, g) => s + g.wearCount);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(width: 110, child: Text(cat.localizedLabel(l10n), style: Theme.of(context).textTheme.labelMedium)),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: (wears / maxWears).clamp(0.0, 1.0),
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('${catPieces.length} / $wears×', style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        if (mostWorn.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(l10n.mostWorn, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final g in mostWorn.take(5))
            ListTile(
              leading: SizedBox(width: 42, height: 42, child: GarmentImage(garment: g)),
              title: Text(g.name),
              trailing: FabricTag(label: l10n.wearCountLabel(g.wearCount)),
            ),
        ],
        if (withPrice.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(l10n.costPerWear, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final g in withPrice.take(6))
            ListTile(
              leading: SizedBox(width: 42, height: 42, child: GarmentImage(garment: g)),
              title: Text(g.name),
              subtitle: Text('${g.purchasePrice!.toStringAsFixed(0)} ${l10n.egpCurrency}'),
              trailing: FabricTag(
                label: '${(g.purchasePrice! / (g.wearCount > 0 ? g.wearCount : 1)).toStringAsFixed(0)} ${l10n.egpCurrency}',
              ),
            ),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return PaperPatternCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
