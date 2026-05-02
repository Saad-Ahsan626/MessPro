class StudentModel {
  final String uid;
  final String email;
  final String name;
  final String rollNumber;
  final String role;
  final bool isActive;

  const StudentModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.rollNumber,
    required this.role,
    required this.isActive,
  });

  factory StudentModel.fromMap(Map<String, dynamic> map, String uid) {
    return StudentModel(
      uid: uid,
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      role: map['role'] ?? 'student',
      isActive: map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'rollNumber': rollNumber,
      'role': role,
      'isActive': isActive,
    };
  }
}