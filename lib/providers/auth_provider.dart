import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/student_model.dart';
import '../data/repositories/auth_repository.dart';
import 'attendance_provider.dart';

// Repository provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

// Auth state — tracks login/logout automatically
final authStateProvider = StreamProvider<bool>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges.map((user) => user != null);
});

// Firebase User provider
final authUserProvider = StreamProvider((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});


// Current user model provider
// Watches authUserProvider so it rebuilds when the logged-in user changes
final currentUserProvider = FutureProvider<StudentModel?>((ref) async {
  final firebaseUser = ref.watch(authUserProvider).asData?.value;
  if (firebaseUser == null) return null;
  final repo = ref.watch(authRepositoryProvider);
  return repo.getCurrentUserModel();
});

// Login state notifier
class LoginNotifier extends StateNotifier<AsyncValue<void>> {
  final AuthRepository _repo;
  final Ref _ref;

  LoginNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<StudentModel?> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final model = await _repo.signIn(email: email, password: password);
      state = const AsyncValue.data(null);
      return model;
    } on AuthException catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return null;
    } catch (e) {
      state = AsyncValue.error(
        AuthException('Unexpected error occurred.'),
        StackTrace.current,
      );
      return null;
    }
  }

  Future<void> signOut() async {
    // Sign out from Firebase + clear local cache
    await _repo.signOut();

    // Invalidate all user-scoped providers so they rebuild fresh
    // for the next user who logs in — prevents stale UID / stale stream errors
    _ref.invalidate(weeklyAttendanceStreamProvider);
    _ref.invalidate(attendanceNotifierProvider);
    _ref.invalidate(todayPendingSyncProvider);
    _ref.invalidate(currentUserProvider);
    _ref.invalidate(serverTimeProvider);

    state = const AsyncValue.data(null);
  }
}

final loginProvider =
    StateNotifierProvider<LoginNotifier, AsyncValue<void>>((ref) {
  return LoginNotifier(ref.watch(authRepositoryProvider), ref);
});