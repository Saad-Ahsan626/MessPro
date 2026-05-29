import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attendance_model.dart';
import '../../core/utils/date_utils.dart';

class AttendanceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _attendanceCollection = 'attendance';
  static const String _countsCollection = 'daily_counts';
  static const String _pendingSyncKey = 'pending_sync_docs';

  // ─────────────────────────────────────
  // READ — Get full week (1 read only)
  // ─────────────────────────────────────

  Future<WeeklyAttendanceModel> getWeekAttendance({
    required String uid,
    required DateTime anyDayInWeek,
  }) async {
    final docId = MessDateUtils.weeklyAttendanceDocId(uid, anyDayInWeek);

    final snap = await _firestore
        .collection(_attendanceCollection)
        .doc(docId)
        .get();

    if (!snap.exists) {
      return WeeklyAttendanceModel.empty(studentId: uid, date: anyDayInWeek);
    }

    return WeeklyAttendanceModel.fromMap(snap.data()!, docId);
  }

  // ─────────────────────────────────────
  // STREAM — Real-time week attendance
  // 1 stream listener for entire week
  // ─────────────────────────────────────

  Stream<WeeklyAttendanceModel> weekAttendanceStream({
    required String uid,
    required DateTime anyDayInWeek,
  }) {
    final docId = MessDateUtils.weeklyAttendanceDocId(uid, anyDayInWeek);

    return _firestore
        .collection(_attendanceCollection)
        .doc(docId)
        .snapshots()
        .map((snap) {
          if (!snap.exists) {
            return WeeklyAttendanceModel.empty(
              studentId: uid,
              date: anyDayInWeek,
            );
          }
          return WeeklyAttendanceModel.fromMap(snap.data()!, snap.id);
        });
  }

  // ─────────────────────────────────────
  // WRITE — Mark meal for a specific day
  // Updates weekly doc + daily_counts atomically
  // ─────────────────────────────────────

  Future<void> markAttendance({
    required String uid,
    required DateTime date,
    required bool lunch,
    required bool dinner,
    required bool isOnline,
  }) async {
    final weekDocId = MessDateUtils.weeklyAttendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);
    final countsDocId = dateKey;

    final weekRef = _firestore.collection(_attendanceCollection).doc(weekDocId);
    final countsRef = _firestore.collection(_countsCollection).doc(countsDocId);

    await _firestore.runTransaction((transaction) async {
      // Read current week doc
      final currentSnap = await transaction.get(weekRef);

      // Get previous state for this specific day
      bool wasLunch = false;
      bool wasDinner = false;

      if (currentSnap.exists) {
        final model = WeeklyAttendanceModel.fromMap(
          currentSnap.data()!,
          currentSnap.id,
        );
        final dayData = model.getDay(date);
        wasLunch = dayData.lunch;
        wasDinner = dayData.dinner;
      }

      // Build updated week data
      // We use dot notation to update only the specific day
      // without overwriting other days
      transaction.set(weekRef, {
        'studentId': uid,
        'weekNumber': MessDateUtils.weekNumber(date),
        'year': MessDateUtils.isoYearOf(date), // ISO year matches the doc ID suffix
        'days': {
          dateKey: {'lunch': lunch, 'dinner': dinner},
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update daily_counts atomically
      // Maintain both arrays (for student lists) and integer counts
      // (for lightweight week summary queries)
      final Map<String, dynamic> countUpdates = {};

      if (lunch && !wasLunch) {
        countUpdates['lunchStudentIds'] = FieldValue.arrayUnion([uid]);
        countUpdates['lunchCount'] = FieldValue.increment(1);
      } else if (!lunch && wasLunch) {
        countUpdates['lunchStudentIds'] = FieldValue.arrayRemove([uid]);
        countUpdates['lunchCount'] = FieldValue.increment(-1);
      }

      if (dinner && !wasDinner) {
        countUpdates['dinnerStudentIds'] = FieldValue.arrayUnion([uid]);
        countUpdates['dinnerCount'] = FieldValue.increment(1);
      } else if (!dinner && wasDinner) {
        countUpdates['dinnerStudentIds'] = FieldValue.arrayRemove([uid]);
        countUpdates['dinnerCount'] = FieldValue.increment(-1);
      }

      if (countUpdates.isNotEmpty) {
        countUpdates['date'] = dateKey;
        countUpdates['lastUpdated'] = FieldValue.serverTimestamp();
        transaction.set(countsRef, countUpdates, SetOptions(merge: true));
      }
    });

    // Track pending sync
    if (!isOnline) {
      await _addPendingSync(weekDocId);
    } else {
      await _removePendingSync(weekDocId);
    }
  }

  // ─────────────────────────────────────
  // PENDING SYNC REGISTRY
  // ─────────────────────────────────────

  Future<void> _addPendingSync(String docId) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_pendingSyncKey) ?? [];
    if (!existing.contains(docId)) {
      existing.add(docId);
      await prefs.setStringList(_pendingSyncKey, existing);
    }
  }

  Future<void> _removePendingSync(String docId) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_pendingSyncKey) ?? [];
    existing.remove(docId);
    await prefs.setStringList(_pendingSyncKey, existing);
  }

  Future<List<String>> getPendingSyncDocs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_pendingSyncKey) ?? [];
  }

  Future<void> clearAllPendingSync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingSyncKey);
  }

  Future<bool> isPendingSync(String weekDocId) async {
    final pending = await getPendingSyncDocs();
    return pending.contains(weekDocId);
  }
}
