import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/add_garment_sheet.dart';
import 'package:taqm_mobile/features/closet/presentation/batch_upload_screen.dart';
import 'package:taqm_mobile/features/closet/presentation/garment_detail_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

enum _ClosetSort { newest, mostWorn, color }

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
  _ClosetSort _sort = _ClosetSort.newest;

  void _openAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const AddGarmentSheet(),
    );
  }

  void _openBatchUpload() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BatchUploadScreen()),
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
        title: Text(l10n.openCloset),
        actions: [
          if (pendingCount > 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ActionChip(
                avatar: const Icon(Icons.sync_rounded, size: 15),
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
            tooltip: l10n.clothingStudioTitle,
            onPressed: () => context.push('/studio'),
            icon: const Icon(Icons.auto_fix_high_outlined),
          ),
          IconButton(
            tooltip: l10n.batchUploadTab,
            onPressed: _openBatchUpload,
            icon: const Icon(Icons.collections_outlined),
          ),
          PopupMenuButton<_ClosetSort>(
            tooltip: l10n.sortNewest,
            initialValue: _sort,
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => [
              PopupMenuItem(value: _ClosetSort.newest, child: Text(l10n.sortNewest)),
              PopupMenuItem(value: _ClosetSort.mostWorn, child: Text(l10n.sortMostWorn)),
              PopupMenuItem(value: _ClosetSort.color, child: Text(l10n.sortColor)),
            ],
          ),
          IconButton(
            tooltip: l10n.favoritesOnly,
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            icon: Icon(
              _favoritesOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _favoritesOnly ? cs.error : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.addPiece),
      ),
      body: Column(
        children: [
          if (!isOnline)
            Container(
              width: double.infinity,
              color: cs.secondaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 17, color: cs.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l10n.offlineModeBanner, style: Theme.of(context).textTheme.labelMedium),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: l10n.searchCloset,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 40,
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
                    onTap: () => setState(
                      () => _selectedCategory = _selectedCategory == cat ? null : cat,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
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
          Expanded(
            child: garmentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('$err')),
              data: (allGarments) {
                if (allGarments.isEmpty) {
                  return EmptyAtelierState(
                    icon: Icons.checkroom_outlined,
                    title: l10n.closetEmptyTitle,
                    subtitle: l10n.closetEmptySubtitle,
                    actionLabel: l10n.addPiece,
                    onAction: _openAddSheet,
                  );
                }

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
                    final hay =
                        '${g.name} ${g.subType} ${g.primaryColor} ${g.brand ?? ''}'.toLowerCase();
                    if (!hay.contains(_search)) return false;
                  }
                  return true;
                }).toList();

                switch (_sort) {
                  case _ClosetSort.mostWorn:
                    filtered.sort((a, b) => b.wearCount.compareTo(a.wearCount));
                  case _ClosetSort.color:
                    filtered.sort((a, b) => a.primaryColor.compareTo(b.primaryColor));
                  case _ClosetSort.newest:
                    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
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
                                  onSelected: (sel) => setState(
                                    () => _selectedColor = sel ? colorName : null,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final g = filtered[idx];
                          return _WardrobeGridCard(
                            garment: g,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => GarmentDetailScreen(garmentId: g.id),
                                ),
                              );
                            },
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

class _WardrobeGridCard extends StatelessWidget {
  final GarmentModel garment;
  final VoidCallback onTap;

  const _WardrobeGridCard({required this.garment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBg = isDark ? TaqmColors.nightStone : TaqmColors.warmOffWhite;

    return Semantics(
      button: true,
      label: '${garment.name}, ${garment.category.localizedLabel(l10n)}',
      child: PaperPatternCard(
        padding: const EdgeInsets.all(10),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: tileBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Hero(
                      tag: 'garment_${garment.id}',
                      child: GarmentImage(garment: garment, fit: BoxFit.contain),
                    ),
                  ),
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: garment.colorValue,
                        shape: BoxShape.circle,
                        border: Border.all(color: cs.surface, width: 1.5),
                      ),
                    ),
                  ),
                  if (garment.isFavorite)
                    PositionedDirectional(
                      top: 6,
                      start: 6,
                      child: Icon(Icons.favorite_rounded, size: 15, color: cs.error),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              garment.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 2),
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
                        color: TaqmColors.softBlueAccent,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
