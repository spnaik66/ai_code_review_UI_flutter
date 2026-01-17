import 'package:cyberpunk/core/router/go_router_refresh_stream.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:cyberpunk/features/auth/presentation/pages/login_screen.dart';
import 'package:cyberpunk/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  final AuthService authService;

  AppRouter(this.authService);

  late final GoRouter router = GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    refreshListenable: GoRouterRefreshStream(authService.authStateChanges),
    redirect: (context, state) {
      final isLoggedIn = authService.currentUser != null;
      final isLoggingIn = state.uri.toString() == '/login';

      if (!isLoggedIn && !isLoggingIn) {
        return '/login';
      }

      if (isLoggedIn && isLoggingIn) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
    ],
  );
}
