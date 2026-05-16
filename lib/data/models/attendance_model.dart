import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/date_utils.dart';

/// Stores one student's attendance for an entire week
/// Document ID: {uid}_W{weekNumber}_{year}
class WeeklyAttendanceModel {
  final String docId;
  final String studentId;
  final int weekNumber;
  final int year;

  /// Map of dateKey (yyyy-MM-dd) → DayAttendance
  final Map<String, DayAttendance> days;

  final DateTime? updatedAt;

  const WeeklyAttendanceModel({
    required this.docId,
    required this.studentId,
    required this.weekNumber,
    required this.year,
    required this.days,
    this.updatedAt,
  });

  /// Empty week — all days absent
  factory WeeklyAttendanceModel.empty({
    required String studentId,
    required DateTime date,
  }) {
    final week = MessDateUtils.weekNumber(date);
    final year = date.year;
    final docId = '${studentId}_W${week}_$year';

    return WeeklyAttendanceModel(
      docId: docId,
      studentId: studentId,
      weekNumber: week,
      year: year,
      days: {},
    );
  }

  factory WeeklyAttendanceModel.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    final rawDays = map['days'] as Map<String, dynamic>? ?? {};
    final days = rawDays.map(
      (key, value) =>
          MapEntry(key, DayAttendance.fromMap(value as Map<String, dynamic>)),
    );

    return WeeklyAttendanceModel(
      docId: docId,
      studentId: map['studentId'] ?? '',
      weekNumber: map['weekNumber'] ?? 0,
      year: map['year'] ?? 0,
      days: days,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'weekNumber': weekNumber,
      'year': year,
      'days': days.map((key, value) => MapEntry(key, value.toMap())),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Get attendance for a specific date
  DayAttendance getDay(DateTime date) {
    final key = MessDateUtils.toDateKey(date);
    return days[key] ?? DayAttendance.absent();
  }

  /// Returns a copy with one day updated
  WeeklyAttendanceModel withDayUpdated(
    DateTime date,
    DayAttendance dayAttendance,
  ) {
    final key = MessDateUtils.toDateKey(date);
    final updatedDays = Map<String, DayAttendance>.from(days);
    updatedDays[key] = dayAttendance;

    return WeeklyAttendanceModel(
      docId: docId,
      studentId: studentId,
      weekNumber: weekNumber,
      year: year,
      days: updatedDays,
    );
  }
}

/// Attendance for a single day
class DayAttendance {
  final bool lunch;
  final bool dinner;

  const DayAttendance({required this.lunch, required this.dinner});

  factory DayAttendance.absent() {
    return const DayAttendance(lunch: false, dinner: false);
  }

  factory DayAttendance.fromMap(Map<String, dynamic> map) {
    return DayAttendance(
      lunch: map['lunch'] ?? false,
      dinner: map['dinner'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {'lunch': lunch, 'dinner': dinner};
  }

  DayAttendance copyWith({bool? lunch, bool? dinner}) {
    return DayAttendance(
      lunch: lunch ?? this.lunch,
      dinner: dinner ?? this.dinner,
    );
  }
}

/// Keep AttendanceModel as alias for backward compatibility
/// with daily_counts transaction logic
class AttendanceModel {
  final String docId;
  final String studentId;
  final String date;
  final bool lunch;
  final bool dinner;

  const AttendanceModel({
    required this.docId,
    required this.studentId,
    required this.date,
    required this.lunch,
    required this.dinner,
  });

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
    );
  }
}
