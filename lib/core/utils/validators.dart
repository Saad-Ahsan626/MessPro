
class Validators {
  Validators._();

  static const String _allowedDomain = '@student.uet.edu.pk';

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!value.trim().endsWith(_allowedDomain)) {
      return 'Only @student.uet.edu.pk emails are allowed';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }
}
