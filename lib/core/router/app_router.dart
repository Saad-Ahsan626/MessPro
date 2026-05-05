import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/auth/screens/splash_screen.dart';
import '../../presentation/auth/screens/login_screen.dart';
import '../../presentation/student/screens/student_home_screen.dart';
import '../../presentation/student/screens/weekly_view_screen.dart';
import '../../presentation/manager/screens/manager_home_screen.dart';
import '../../providers/auth_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: '/student',
        builder: (_, __) => const StudentHomeScreen(),
        routes: [
          GoRoute(path: 'weekly', builder: (_, __) => const WeeklyViewScreen()),
        ],
      ),
      GoRoute(path: '/manager', builder: (_, __) => const ManagerHomeScreen()),
    ],
  );

  ref.listen(authStateProvider, (previous, next) {
    final isLoggedIn = next.asData?.value;
    if (isLoggedIn == null) return;
    if (!isLoggedIn) router.go('/login');
  });

  return router;
});
