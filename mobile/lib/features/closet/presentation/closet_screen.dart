import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/add_garment_sheet.dart';
import 'package:taqm_mobile/features/closet/presentation/garment_detail_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

class ClosetScreen extends ConsumerStatefulWidget {
  const ClosetScreen({super.key});

  @override
  ConsumerState<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends ConsumerState<ClosetScreen> {
  GarmentCategory? _selectedCategory;
  String? _selectedSeason;
  String? _selectedColor;
  bool _favoritesOnly = false;
  String _search = '';

  void _openAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const AddGarmentSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final garmentsAsync = ref.watch(garmentsStreamProvider);
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final pendingCount = ref.watch(pendingMutationsCountProvider).value ?? 0;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const TaqmBrandCrest(size: 36),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.navCloset, style: Theme.of(context).textTheme.headlineMedium),
                Text(l10n.tagline, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ],
        ),
        actions: [
          if (pendingCount > 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ActionChip(
                avatar: const Icon(Icons.sync_rounded, size: 16),
                label: Text('$pendingCount'),
                onPressed: () async {
                  final synced = await ref.read(syncServiceProvider).syncNow();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.syncedCount(synced))),
                    );
                  }
                },
              ),
            ),
          IconButton(
            tooltip: l10n.favoritesOnly,
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            icon: Icon(
              _favoritesOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _favoritesOnly ? cs.tertiary : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: Text(l10n.addPiece),
      ),
      body: Column(
        children: [
          if (!isOnline)
            Container(
              width: double.infinity,
              color: cs.tertiary.withValues(alpha: 0.16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 18, color: cs.tertiary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l10n.offlineModeBanner, style: Theme.of(context).textTheme.labelMedium),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: l10n.searchCloset,
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
          // Category Fabric Tags
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FabricTag(
                  label: l10n.catAll,
                  selected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                for (final cat in GarmentCategory.values) ...[
                  FabricTag(
                    label: cat.localizedLabel(l10n),
                    selected: _selectedCategory == cat,
                    onTap: () => setState(() => _selectedCategory = _selectedCategory == cat ? null : cat),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          // Season & Color Quick Pills
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in {
                          'Spring': l10n.seasonSpring,
                          'Summer': l10n.seasonSummer,
                          'Autumn': l10n.seasonAutumn,
                          'Winter': l10n.seasonWinter,
                        }.entries) ...[
                          FilterChip(
                            label: Text(entry.value),
                            selected: _selectedSeason == entry.key,
                            onSelected: (sel) =>
                                setState(() => _selectedSeason = sel ? entry.key : null),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const StitchDivider(height: 12),
          Expanded(
            child: garmentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('$err')),
              data: (allGarments) {
                final distinctColors = allGarments
                    .map((g) => g.primaryColor)
                    .where((c) => c.isNotEmpty)
                    .toSet()
                    .take(8)
                    .toList();

                final filtered = allGarments.where((g) {
                  if (_selectedCategory != null && g.category != _selectedCategory) return false;
                  if (_favoritesOnly && !g.isFavorite) return false;
                  if (_selectedColor != null && g.primaryColor != _selectedColor) return false;
                  if (_selectedSeason != null &&
                      !g.seasons.contains(_selectedSeason) &&
                      !g.seasons.contains('AllSeason')) {
                    return false;
                  }
                  if (_search.isNotEmpty) {
                    final hay = '${g.name} ${g.subType} ${g.primaryColor} ${g.brand ?? ''}'.toLowerCase();
                    if (!hay.contains(_search)) return false;
                  }
                  return true;
                }).toList();

                if (allGarments.isEmpty) {
                  return EmptyAtelierState(
                    icon: Icons.checkroom_rounded,
                    title: l10n.closetEmptyTitle,
                    subtitle: l10n.closetEmptySubtitle,
                    actionLabel: l10n.addPiece,
                    onAction: _openAddSheet,
                  );
                }

                return Column(
                  children: [
                    if (distinctColors.isNotEmpty)
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            for (final colorName in distinctColors) ...[
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: 6),
                                child: ChoiceChip(
                                  label: Text(colorName, style: Theme.of(context).textTheme.labelSmall),
                                  selected: _selectedColor == colorName,
                                  onSelected: (sel) =>
                                      setState(() => _selectedColor = sel ? colorName : null),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Expanded(
                      child: _MoodboardCollage(
                        garments: filtered,
                        onTap: (garment) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => GarmentDetailScreen(garmentId: garment.id),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tailor's Moodboard Collage: organic staggered cut-out pieces with slight ±1.6° tilt.
class _MoodboardCollage extends StatelessWidget {
  final List<GarmentModel> garments;
  final ValueChanged<GarmentModel> onTap;

  const _MoodboardCollage({required this.garments, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final left = <GarmentModel>[];
    final right = <GarmentModel>[];
    for (var i = 0; i < garments.length; i++) {
      if (i.isEven) {
        left.add(garments[i]);
      } else {
        right.add(garments[i]);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 96),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < left.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _MoodboardPieceCard(
                      garment: left[i],
                      index: i * 2,
                      onTap: () => onTap(left[i]),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                children: [
                  for (var i = 0; i < right.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _MoodboardPieceCard(
                        garment: right[i],
                        index: i * 2 + 1,
                        onTap: () => onTap(right[i]),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodboardPieceCard extends StatelessWidget {
  final GarmentModel garment;
  final int index;
  final VoidCallback onTap;

  const _MoodboardPieceCard({
    required this.garment,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final tiltDeg = reduceMotion ? 0.0 : ((index % 3 == 0) ? -1.4 : (index % 3 == 1 ? 1.5 : -0.6));
    final imageHeight = (index % 3 == 0) ? 168.0 : (index % 3 == 1 ? 142.0 : 184.0);

    return Semantics(
      button: true,
      label: '${garment.name}, ${garment.category.localizedLabel(l10n)}',
      child: Transform.rotate(
        angle: tiltDeg * math.pi / 180,
        child: Material(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outline.withValues(alpha: 0.72)),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        height: imageHeight,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: garment.colorValue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Hero(
                          tag: 'garment_${garment.id}',
                          child: GarmentImage(garment: garment),
                        ),
                      ),
                      PositionedDirectional(
                        top: 6,
                        end: 6,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: garment.colorValue,
                            shape: BoxShape.circle,
                            border: Border.all(color: cs.surface, width: 1.5),
                          ),
                        ),
                      ),
                      if (garment.isFavorite)
                        PositionedDirectional(
                          top: 4,
                          start: 6,
                          child: Icon(Icons.push_pin_rounded, size: 16, color: cs.tertiary),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    garment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          garment.subType,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      Text(
                        '${garment.wearCount}×',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
