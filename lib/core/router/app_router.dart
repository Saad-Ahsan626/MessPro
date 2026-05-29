import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/user_role.dart';
import '../../presentation/auth/screens/splash_screen.dart';
import '../../presentation/auth/screens/login_screen.dart';
import '../../presentation/student/screens/student_home_screen.dart';
import '../../presentation/manager/screens/manager_home_screen.dart';
import '../../providers/auth_provider.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: '/student',
        builder: (_, __) => const StudentHomeScreen(),
      ),
      GoRoute(path: '/manager', builder: (_, __) => const ManagerHomeScreen()),
    ],
  );

  ref.listen(authStateProvider, (previous, next) {
    final isLoggedIn = next.asData?.value;
    if (isLoggedIn == null) return;

    if (!isLoggedIn) {
      // Session ended or user logged out — always redirect to login
      router.go('/login');
      return;
    }

    // Auth just became true: if the user is still on an auth screen
    // (e.g., navigated back to /login while authenticated, or token
    // refreshed), redirect them to the correct home screen.
    final currentPath =
        router.routerDelegate.currentConfiguration.uri.toString();
    if (currentPath == '/login' || currentPath == '/splash') {
      final userModel = ref.read(currentUserProvider).asData?.value;
      if (userModel != null) {
        final role = UserRoleExtension.fromString(userModel.role);
        router.go(role == UserRole.manager ? '/manager' : '/student');
      }
      // If userModel is null the cached data isn't ready yet —
      // SplashScreen._navigate() already handles the initial fetch & route.
    }
  });

  return router;
});
