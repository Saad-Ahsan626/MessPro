enum UserRole { student, manager, unknown }

extension UserRoleExtension on UserRole {
  String get value {
    switch (this) {
      case UserRole.student:
        return 'student';
      case UserRole.manager:
        return 'manager';
      case UserRole.unknown:
        return 'unknown';
    }
  }

  static UserRole fromString(String role) {
    switch (role) {
      case 'student':
        return UserRole.student;
      case 'manager':
        return UserRole.manager;
      default:
        return UserRole.unknown;
    }
  }
}
