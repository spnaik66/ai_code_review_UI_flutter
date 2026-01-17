import 'package:cyberpunk/core/router/go_router_refresh_stream.dart';
import 'package:cyberpunk/core/router/project_board_wrapper.dart';
import 'package:cyberpunk/features/analytics/presentation/pages/analytics_screen.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:cyberpunk/features/auth/presentation/pages/login_screen.dart';
import 'package:cyberpunk/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:cyberpunk/features/kanban/presentation/pages/projects_list_screen.dart';
import 'package:cyberpunk/features/review_preference/presentation/pages/review_preference_screen.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  final AuthService authService;

  AppRouter(this.authService);

  late final GoRouter router = GoRouter(
    initialLocation: '/operations',
    debugLogDiagnostics: true,
    refreshListenable: GoRouterRefreshStream(authService.authStateChanges),
    redirect: (context, state) {
      final isLoggedIn = authService.currentUser != null;
      final isLoggingIn = state.uri.toString() == '/login';
      final isRoot = state.uri.toString() == '/';

      // Redirect root to operations
      if (isRoot && isLoggedIn) {
        return '/operations';
      }

      // Protect routes - redirect to login if not authenticated
      if (!isLoggedIn && !isLoggingIn) {
        return '/login';
      }

      // Redirect to operations if logged in and trying to access login
      if (isLoggedIn && isLoggingIn) {
        return '/operations';
      }

      return null;
    },
    routes: [
      // Login route (public)
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      // Dashboard shell with nested routes
      GoRoute(path: '/', redirect: (context, state) => '/operations'),
      GoRoute(
        path: '/operations',
        name: 'operations',
        builder: (context, state) =>
            const DashboardScreen(child: ProjectsListScreen()),
      ),
      GoRoute(
        path: '/operations/project/:projectId',
        name: 'project-board',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId']!;
          return DashboardScreen(
            child: ProjectBoardWrapper(projectId: projectId),
          );
        },
      ),
      GoRoute(
        path: '/analytics',
        name: 'analytics',
        builder: (context, state) =>
            const DashboardScreen(child: AnalyticsScreen()),
      ),
      GoRoute(
        path: '/review-preference',
        name: 'review-preference',
        builder: (context, state) =>
            const DashboardScreen(child: ReviewPreferenceScreen()),
      ),
    ],
  );
}
