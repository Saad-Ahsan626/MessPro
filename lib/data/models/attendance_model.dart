import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  final String docId; // {uid}_{yyyy-MM-dd}`
  final String studentId; // Firebase Auth UID
  final String date;
  final bool lunch;
  final bool dinner;
  final DateTime? updatedAt;

  const AttendanceModel({
    required this.docId,
    required this.studentId,
    required this.date,
    required this.lunch,
    required this.dinner,
    this.updatedAt,
  });

  /// Default = absent for both meals
  factory AttendanceModel.absent({
    required String studentId,
    required String date,
  }) {
    return AttendanceModel(
      docId: '${studentId}_$date',
      studentId: studentId,
      date: date,
      lunch: false,
      dinner: false,
    );
  }

  factory AttendanceModel.fromMap(Map<String, dynamic> map, String docId) {
    return AttendanceModel(
      docId: docId,
      studentId: map['studentId']?.toString() ?? '',
      date: map['date']?.toString() ?? '',
      lunch: map['lunch'] == true,
      dinner: map['dinner'] == true,
      updatedAt: map['updatedAt'] is Timestamp 
          ? (map['updatedAt'] as Timestamp).toDate() 
          : null,
    );
  }


  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'date': date,
      'lunch': lunch,
      'dinner': dinner,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  AttendanceModel copyWith({bool? lunch, bool? dinner}) {
    return AttendanceModel(
      docId: docId,
      studentId: studentId,
      date: date,
      lunch: lunch ?? this.lunch,
      dinner: dinner ?? this.dinner,
      updatedAt: updatedAt,
    );
  }
}
