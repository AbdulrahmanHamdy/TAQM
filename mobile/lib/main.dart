import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/router/app_router.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

Future<void> _initFirebaseIfConfigured() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Firebase stays safely disabled until google-services.json / GoogleService-Info.plist is added.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initFirebaseIfConfigured();
  runApp(const ProviderScope(child: TaqmApp()));
}

class TaqmApp extends ConsumerWidget {
  const TaqmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    final adaptiveAccent = ref.watch(adaptiveAccentProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'TAQM • طقم',
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      themeMode: prefs.themeMode,
      theme: TaqmTheme.light(adaptiveAccent: adaptiveAccent),
      darkTheme: TaqmTheme.dark(adaptiveAccent: adaptiveAccent),
      routerConfig: router,
    );
  }
}
