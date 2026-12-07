import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/remote/weather_service.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

class AtelierProfileScreen extends ConsumerWidget {
  const AtelierProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authProvider);
    final prefs = ref.watch(preferencesProvider);
    final pendingCount = ref.watch(pendingMutationsCountProvider).value ?? 0;
    final cs = Theme.of(context).colorScheme;
    final isAr = prefs.locale.languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
        children: [
          PaperPatternCard(
            showStitchBorder: true,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const TaqmBrandCrest(size: 56, useFullCrest: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.displayName ?? l10n.appTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        auth.email ?? l10n.offlineModeBanner,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.accountSection, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                if (auth.isAuthenticated)
                  FilledButton.icon(
                    onPressed: () async {
                      final count = await ref.read(syncServiceProvider).syncNow();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.syncedCount(count))),
                        );
                      }
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: Text('${l10n.syncNow} ($pendingCount)'),
                  )
                else
                  FilledButton.icon(
                    onPressed: () => ref.read(authProvider.notifier).logout(),
                    icon: const Icon(Icons.login_rounded),
                    label: Text(l10n.login),
                  ),
              ],
            ),
          ),
          const StitchDivider(height: 24, showCenterPin: true),
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.genderLabel, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                SegmentedButton<UserGender>(
                  emptySelectionAllowed: true,
                  segments: [
                    ButtonSegment(
                      value: UserGender.male,
                      icon: const Icon(Icons.male_rounded, size: 18),
                      label: Text(l10n.genderMale),
                    ),
                    ButtonSegment(
                      value: UserGender.female,
                      icon: const Icon(Icons.female_rounded, size: 18),
                      label: Text(l10n.genderFemale),
                    ),
                  ],
                  selected: prefs.gender == UserGender.unspecified ? const <UserGender>{} : {prefs.gender},
                  onSelectionChanged: (s) {
                    if (s.isNotEmpty) {
                      ref.read(preferencesProvider.notifier).setGender(s.first);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Text(l10n.languageLabel, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ar', label: Text('العربية (RTL)')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {prefs.locale.languageCode},
                  onSelectionChanged: (s) =>
                      ref.read(preferencesProvider.notifier).setLocale(Locale(s.first)),
                ),
                const SizedBox(height: 16),
                Text(l10n.themeLabel, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(l10n.themeSystem)),
                    ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
                  ],
                  selected: {prefs.themeMode},
                  onSelectionChanged: (s) =>
                      ref.read(preferencesProvider.notifier).setThemeMode(s.first),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<CityPreset>(
                  initialValue: prefs.city,
                  decoration: InputDecoration(labelText: l10n.cityLabel),
                  items: [
                    for (final c in WeatherService.presets)
                      DropdownMenuItem(value: c, child: Text(isAr ? c.nameAr : c.nameEn)),
                  ],
                  onChanged: (c) {
                    if (c != null) ref.read(preferencesProvider.notifier).setCity(c);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperPatternCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.privacyPolicyTitle, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  l10n.aiPrivacyNotice,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (auth.isAuthenticated) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => ref.read(authProvider.notifier).logout(),
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.logout),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: cs.error),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(l10n.deleteAccount),
                    content: Text(l10n.deleteAccountConfirm),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: cs.error),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(l10n.confirm),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(authProvider.notifier).deleteAccount();
                }
              },
              icon: const Icon(Icons.delete_forever_rounded),
              label: Text(l10n.deleteAccount),
            ),
          ],
        ],
      ),
    );
  }
}
