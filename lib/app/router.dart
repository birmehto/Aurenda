import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/providers.dart';
import '../features/catalog/presentation/screens/home_screen.dart';
import '../features/catalog/presentation/screens/live_tv_screen.dart';
import '../features/catalog/presentation/screens/search_screen.dart';
import '../features/favorites/presentation/favorites_screen.dart';
import '../features/player/domain/playback_request.dart';
import '../features/player/presentation/player_screen.dart';
import '../core/routes/app_routes.dart';
import '../features/settings/presentation/connect/connect_screen.dart';
import '../features/settings/presentation/logs/log_viewer_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'app_shell.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerRefreshProvider = Provider<RouterRefreshNotifier>((ref) {
  final notifier = RouterRefreshNotifier();
  ref.listen(credentialsProvider, (_, _) => notifier.refresh());
  ref.onDispose(notifier.dispose);
  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final credentials = ref.read(credentialsProvider);
      if (credentials.isLoading) return null;
      final hasProvider = credentials.value != null;
      final location = state.matchedLocation;
      final onConnect = location == '/connect';
      final onLogs = location == AppRoutes.logs;
      if (!hasProvider) {
        return onConnect || onLogs ? null : AppRoutes.connect;
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.live,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: LiveTvScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: SearchScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.favorites,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: FavoritesScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: SettingsScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.connect,
        builder: (context, state) => const ConnectScreen(),
      ),
      GoRoute(
        path: AppRoutes.logs,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const LogViewerScreen(),
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 180),
          transitionsBuilder: (context, animation, secondary, child) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.player,
        pageBuilder: (context, state) {
          final request = state.extra is PlaybackRequest
              ? state.extra as PlaybackRequest
              : null;
          return CustomTransitionPage(
            key: state.pageKey,
            child: PlayerScreen(request: request),
            transitionDuration: const Duration(milliseconds: 260),
            reverseTransitionDuration: const Duration(milliseconds: 200),
            transitionsBuilder: (context, animation, secondary, child) {
              return FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ),
                child: child,
              );
            },
          );
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('This page could not be found.'),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.goHome(),
              child: const Text('Go home'),
            ),
          ],
        ),
      ),
    ),
  );
});
