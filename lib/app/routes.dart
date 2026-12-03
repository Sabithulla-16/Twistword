import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/gameplay/screens/game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/level_complete/level_complete_screen.dart';
import '../features/level_failed/level_failed_screen.dart';
import '../features/level_select/level_select_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/splash/splash_screen.dart';
import '../shared/widgets/app_bottom_nav.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String levels = '/levels';
  static const String collection = '/collection';
  static const String settings = '/settings';
  static const String settingsStandalone = '/settings-modal';
  static const String game = '/game';
  static const String complete = '/complete';
  static const String failed = '/failed';

  static String gameLevel(int levelId) => '/game/$levelId';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final loc = state.matchedLocation;
          final index = switch (loc) {
            AppRoutes.levels => 1,
            AppRoutes.collection => 2,
            AppRoutes.settings => 3,
            _ => 0,
          };
          return Scaffold(
            body: child,
            bottomNavigationBar: AppBottomNav(
              currentIndex: index,
              onTap: (i) {
                switch (i) {
                  case 0:
                    context.go(AppRoutes.home);
                  case 1:
                    context.go(AppRoutes.levels);
                  case 2:
                    context.go(AppRoutes.collection);
                  case 3:
                    context.go(AppRoutes.settings);
                }
              },
            ),
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.levels,
            builder: (context, state) => const LevelSelectScreen(),
          ),
          GoRoute(
            path: AppRoutes.collection,
            builder: (context, state) =>
                const _PlaceholderPage(title: 'Collection'),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) =>
                const _PlaceholderPage(title: 'Settings'),
          ),
        ],
      ),
      GoRoute(
        path: '${AppRoutes.game}/:levelId',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['levelId'] ?? '1') ?? 1;
          final autoHint = state.uri.queryParameters['hint'] == '1';
          return GameScreen(levelId: id, autoHint: autoHint);
        },
      ),
      GoRoute(
        path: AppRoutes.settingsStandalone,
        builder: (context, state) => const _PlaceholderPage(title: 'Settings'),
      ),
      GoRoute(
        path: AppRoutes.complete,
        builder: (context, state) => const LevelCompleteScreen(),
      ),
      GoRoute(
        path: AppRoutes.failed,
        builder: (context, state) => const LevelFailedScreen(),
      ),
    ],
  );
});

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(title)));
  }
}
