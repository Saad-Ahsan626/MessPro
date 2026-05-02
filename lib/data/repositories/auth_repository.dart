import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student_model.dart';
import '../models/user_role.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _allowedDomain = '@student.uet.edu.pk';

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<StudentModel> signIn({
    required String email,
    required String password,
  }) async {
    // Step 1: Domain validation — client side first
    if (!email.trim().endsWith(_allowedDomain)) {
      throw AuthException('Only @student.uet.edu.pk emails are allowed.');
    }

    // Step 2: Firebase Auth sign in
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = credential.user!.uid;

      // Step 3: Whitelist check in Firestore
      final userDoc = await _firestore.collection('users').doc(uid).get();

      if (!userDoc.exists) {
        await _auth.signOut();
        throw AuthException(
          'Your account is not registered. Contact your hostel admin.',
        );
      }

      final data = userDoc.data()!;

      // Step 4: Active check
      if (data['isActive'] == false) {
        await _auth.signOut();
        throw AuthException(
          'Your account has been deactivated. Contact your hostel admin.',
        );
      }

      return StudentModel.fromMap(data, uid);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e.code));
    }
  }

  Future<void> signOut() async {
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