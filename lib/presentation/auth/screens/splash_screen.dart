import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/user_role.dart';
import '../../../providers/auth_provider.dart';


class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
  // Give Firebase Auth stream time to emit first value
  await Future.delayed(const Duration(seconds: 2));

  if (!mounted) return;

  // Read auth state — wait for stream to have a value
  final user = await ref.read(authRepositoryProvider).authStateChanges.first;
  final authStateValue = user != null;

  if (!mounted) return;

  if (!authStateValue) {
    context.go('/login');
    return;
  }

  // User is logged in — get their role
  final userModel = await ref.read(currentUserProvider.future);

  if (!mounted) return;

  if (userModel == null) {
    context.go('/login');
    return;
  }

  final role = UserRoleExtension.fromString(userModel.role);
  if (role == UserRole.manager) {
    context.go('/manager');
  } else {
    context.go('/student');
  }
}

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu, size: 80, color: Colors.white),
            SizedBox(height: 16),
            Text(
              AppStrings.appName,
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 8),
            Text(
              AppStrings.tagline,
              style: TextStyle(fontSize: 14, color: Colors.white70),
            ),
            SizedBox(height: 48),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}
