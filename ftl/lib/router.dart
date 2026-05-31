import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'features/auth/login_screen.dart';
import 'features/finance/finance_screen.dart';
import 'features/hermes/chat_screen.dart';
import 'features/hermes/hermes_screen.dart';
import 'features/home/home_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/task/task_detail_screen.dart';
import 'providers/auth_provider.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/hermes',
    redirect: (context, state) {
      if (auth.isLoading) return null;

      final hasUser = auth.asData?.value != null;
      final onLogin = state.matchedLocation == '/login';

      if (!hasUser && !onLogin) return '/login';
      if (hasUser && onLogin) return '/hermes';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/hermes',
              builder: (context, state) => const HermesScreen(),
              routes: [
                GoRoute(
                  path: 'chat/:sessionId',
                  builder: (context, state) => ChatScreen(
                    sessionId: state.pathParameters['sessionId']!,
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/tasks',
              builder: (context, state) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/finance',
              builder: (context, state) => const FinanceScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/task/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            TaskDetailScreen(taskId: state.pathParameters['id']!),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Route error: ${state.error}')),
    ),
  );
});
