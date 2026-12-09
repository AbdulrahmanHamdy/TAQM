import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/features/auth/presentation/auth_screen.dart';
import 'package:taqm_mobile/features/closet/presentation/closet_screen.dart';
import 'package:taqm_mobile/features/diary/presentation/diary_stats_screen.dart';
import 'package:taqm_mobile/features/fit_check/presentation/fit_check_screen.dart';
import 'package:taqm_mobile/features/home/presentation/home_screen.dart';
import 'package:taqm_mobile/features/planner/presentation/week_planner_screen.dart';
import 'package:taqm_mobile/features/profile/presentation/atelier_profile_screen.dart';
import 'package:taqm_mobile/features/splash/presentation/splash_screen.dart';
import 'package:taqm_mobile/features/studio/presentation/clothing_studio_screen.dart';
import 'package:taqm_mobile/features/stylist/presentation/stylist_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<AuthSessionState>(ref.read(authProvider));
  ref.listen<AuthSessionState>(authProvider, (_, next) => authNotifier.value = next);
  ref.onDispose(authNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final auth = authNotifier.value;
      if (!auth.initialized) return null;
      final loc = state.matchedLocation;
      if (loc == '/splash') return null;
      final onAuth = loc == '/auth';
      if (!auth.canEnterApp && !onAuth) return '/auth';
      if (auth.canEnterApp && onAuth) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (_, _) => const AuthScreen(),
      ),
      GoRoute(
        path: '/diary',
        builder: (_, _) => const DiaryStatsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const AtelierProfileScreen(),
      ),
      GoRoute(
        path: '/studio',
        builder: (_, _) => const ClothingStudioScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _AtelierShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/closet', builder: (_, _) => const ClosetScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/fit-check', builder: (_, _) => const FitCheckScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/stylist', builder: (_, _) => const StylistScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/planner', builder: (_, _) => const WeekPlannerScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AtelierShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const _AtelierShell({required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (idx) => navigationShell.goBranch(
          idx,
          initialLocation: idx == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.checkroom_outlined),
            selectedIcon: const Icon(Icons.checkroom_rounded),
            label: l10n.navCloset,
          ),
          NavigationDestination(
            icon: const Icon(Icons.camera_enhance_outlined),
            selectedIcon: const Icon(Icons.camera_enhance_rounded),
            label: l10n.navFitCheck,
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome_rounded),
            label: l10n.navOutfits,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_view_week_outlined),
            selectedIcon: const Icon(Icons.calendar_view_week_rounded),
            label: l10n.navPlanner,
          ),
        ],
      ),
    );
  }
}
