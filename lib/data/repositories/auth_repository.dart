import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student_model.dart';
import '../models/user_role.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/services/cache_service.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _studentDomain = '@student.uet.edu.pk';

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<StudentModel> signIn({
    required String email,
    required String password,
  }) async {
    // Step 1 — Basic email format is validated in UI layer (validators.dart)
    // No domain check here yet — we check role first

    try {
      // Step 2 — Firebase Auth sign in
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = credential.user!.uid;

      // Step 3 — Whitelist check in Firestore
      final userDoc = await _firestore.collection('users').doc(uid).get();

      if (!userDoc.exists) {
        await _auth.signOut();
        throw AuthException(
          'Your account is not registered. Contact your hostel admin.',
        );
      }

      final data = userDoc.data()!;
      final role = data['role'] as String? ?? 'unknown';

      // Step 4 — Domain validation based on role
      // Students MUST use @student.uet.edu.pk
      // Managers can use any email
      if (role == 'student' && !email.trim().endsWith(_studentDomain)) {
        await _auth.signOut();
        throw AuthException(
          'Students must sign in with their @student.uet.edu.pk email.',
        );
      }

      // Step 5 — Active status check
      if (data['isActive'] == false) {
        await _auth.signOut();
        throw AuthException(
          'Your account has been deactivated. Contact your hostel admin.',
        );
      }

      if (role == 'student') {
        await LocalNotificationService.scheduleWeeklyReminder();
      }

      return StudentModel.fromMap(data, uid);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e.code));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('An unexpected error occurred. Please try again.');
    }
  }

  Future<void> signOut() async {
    // Cancel notifications
    await LocalNotificationService.cancelWeeklyReminder();
    // Clear all local cache on logout
    await CacheService.clearAll();
    await _auth.signOut();
  }

  Future<StudentModel?> getCurrentUserModel() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;

    return StudentModel.fromMap(doc.data()!, user.uid);
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Invalid email format.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return 'An error occurred. Please try again.';
    }
  }

  UserRole getRoleFromModel(StudentModel model) {
    return UserRoleExtension.fromString(model.role);
  }
}
