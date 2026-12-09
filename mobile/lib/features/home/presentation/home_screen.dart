import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/batch_upload_screen.dart';
import 'package:taqm_mobile/features/stylist/presentation/outfit_canvas_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final prefs = ref.watch(preferencesProvider);
    final isAr = prefs.locale.languageCode == 'ar';
    final garments = ref.watch(garmentsStreamProvider).value ?? const [];
    final outfits = ref.watch(outfitsStreamProvider).value ?? const [];
    final forecasts = ref.watch(weatherForecastProvider).value ?? const [];
    final logs = ref.watch(wearLogsStreamProvider).value ?? const [];
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final pendingCount = ref.watch(pendingMutationsCountProvider).value ?? 0;

    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final plannedToday = outfits.where((o) => o.plannedDate == todayIso).firstOrNull;
    final todaysForecast = forecasts.isNotEmpty ? forecasts.first : null;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const TaqmBrandCrest(size: 32),
            const SizedBox(width: 10),
            Text(l10n.appTitle, style: Theme.of(context).textTheme.headlineMedium),
          ],
        ),
        actions: [
          if (pendingCount > 0)
            IconButton(
              tooltip: l10n.syncNow,
              onPressed: () => ref.read(syncServiceProvider).syncNow().catchError((_) => 0),
              icon: Badge.count(
                count: pendingCount,
                child: const Icon(Icons.sync_rounded),
              ),
            ),
          IconButton(
            tooltip: l10n.themeLabel,
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => ref
                .read(preferencesProvider.notifier)
                .toggleDarkMode(Theme.of(context).brightness),
          ),
          IconButton(
            tooltip: l10n.diaryTitle,
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => context.push('/diary'),
          ),
          IconButton(
            tooltip: l10n.navProfile,
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          if (!isOnline)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cs.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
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

          if (prefs.gender == UserGender.unspecified) ...[
            PaperPatternCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.genderPromptTitle, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    l10n.genderPromptSubtitle,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ref.read(preferencesProvider.notifier).setGender(UserGender.male),
                          icon: const Icon(Icons.male_rounded, size: 18),
                          label: Text(l10n.genderMale),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ref.read(preferencesProvider.notifier).setGender(UserGender.female),
                          icon: const Icon(Icons.female_rounded, size: 18),
                          label: Text(l10n.genderFemale),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Prominent Fit Check AI Card
          PaperPatternCard(
            showStitchBorder: true,
            onTap: () => context.go('/fit-check'),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: TaqmColors.softBlueAccent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.camera_enhance_outlined,
                    color: TaqmColors.softBlueAccent,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.fitCheckCardTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.fitCheckCardSubtitle,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 16, color: cs.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Free On-Device AI Clothing Photo Studio Card
          PaperPatternCard(
            onTap: () => context.push('/studio'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.auto_fix_high_outlined, color: cs.onSurface, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.clothingStudioTitle, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        l10n.clothingStudioSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 15, color: cs.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Today's Outfit Card (Flat-Lay preview if planned)
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.todaysOutfit, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    if (todaysForecast != null)
                      FabricTag(
                        label:
                            '${todaysForecast.tempMaxC.round()}° / ${todaysForecast.tempMinC.round()}°',
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (plannedToday != null) ...[
                  Text(
                    plannedToday.name,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  FlatLayOutfitView(
                    items: plannedToday.items.isNotEmpty
                        ? plannedToday.items
                        : FlatLayLayoutCalculator.arrange(
                            plannedToday.items
                                .map((i) => i.garment)
                                .whereType<GarmentModel>()
                                .toList(),
                          ),
                    height: 265,
                    interactive: false,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OutfitCanvasScreen(initialOutfit: plannedToday),
                        ),
                      );
                    },
                    child: Text(l10n.openCanvas),
                  ),
                ] else ...[
                  Text(
                    l10n.noOutfitPlannedToday,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.go('/stylist'),
                          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                          label: Text(l10n.stylistTitle),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.go('/planner'),
                          child: Text(l10n.plannerTitle),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Quick Studio Cards Grid (Wardrobe, Batch Add, Generator, Planner)
          Row(
            children: [
              Expanded(
                child: _HomeStudioTile(
                  icon: Icons.checkroom_outlined,
                  title: l10n.openCloset,
                  subtitle: '${garments.length} ${l10n.totalPieces}',
                  onTap: () => context.go('/closet'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HomeStudioTile(
                  icon: Icons.collections_outlined,
                  title: l10n.batchUploadTab,
                  subtitle: l10n.addPiece,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const BatchUploadScreen()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _HomeStudioTile(
                  icon: Icons.auto_awesome_outlined,
                  title: l10n.stylistTitle,
                  subtitle: '${outfits.length} ${l10n.totalOutfits}',
                  onTap: () => context.go('/stylist'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HomeStudioTile(
                  icon: Icons.calendar_today_outlined,
                  title: l10n.plannerTitle,
                  subtitle: todaysForecast != null
                      ? '${isAr ? prefs.city.nameAr : prefs.city.nameEn} • ${todaysForecast.describe(isAr)}'
                      : (isAr ? prefs.city.nameAr : prefs.city.nameEn),
                  onTap: () => context.go('/planner'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PaperPatternCard(
            onTap: () => context.push('/diary'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(Icons.insights_outlined, size: 22, color: TaqmColors.softBlueAccent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.diaryTitle, style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        '${logs.length} ${l10n.totalLogs}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 15, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeStudioTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HomeStudioTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PaperPatternCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: cs.secondaryContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: cs.onSurface),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
