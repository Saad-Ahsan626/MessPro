import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_model.dart';
import '../../core/utils/date_utils.dart';

class AttendanceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collection = 'attendance';

  /// Fetches attendance for a specific student on a specific date
  /// Returns absent model if no record exists
  Future<AttendanceModel> getAttendance({
    required String uid,
    required DateTime date,
  }) async {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    final snap = await _firestore.collection(_collection).doc(docId).get();

    if (!snap.exists) {
      return AttendanceModel.absent(studentId: uid, date: dateKey);
    }

    return AttendanceModel.fromMap(snap.data()!, docId);
  }

  /// Fetches attendance for entire week (Mon–Sun) for a student
  Future<Map<String, AttendanceModel>> getWeekAttendance({
    required String uid,
    required List<DateTime> weekDays,
  }) async {
    final Map<String, AttendanceModel> result = {};

    // Batch fetch all 7 days in parallel
    final futures = weekDays.map((date) => getAttendance(uid: uid, date: date));
    final records = await Future.wait(futures);

    for (int i = 0; i < weekDays.length; i++) {
      final key = MessDateUtils.toDateKey(weekDays[i]);
      result[key] = records[i];
    }

    return result;
  }

  /// Marks or updates attendance for a student on a date
  Future<void> markAttendance({
    required String uid,
    required DateTime date,
    required bool lunch,
    required bool dinner,
  }) async {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    final model = AttendanceModel(
      docId: docId,
      studentId: uid,
      date: dateKey,
      lunch: lunch,
      dinner: dinner,
    );

    // set with merge — creates if not exists, updates if exists
    await _firestore
        .collection(_collection)
        .doc(docId)
        .set(model.toMap(), SetOptions(merge: true));
  }

  /// Stream for real-time updates on a single day's attendance
  Stream<AttendanceModel> attendanceStream({
    required String uid,
    required DateTime date,
  }) {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    return _firestore.collection(_collection).doc(docId).snapshots().map((
      snap,
    ) {
      if (!snap.exists) {
        return AttendanceModel.absent(studentId: uid, date: dateKey);
      }
      return AttendanceModel.fromMap(snap.data()!, docId);
    });
  }
}
