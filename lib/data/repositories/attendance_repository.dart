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
  // READ OPERATIONS
  // ─────────────────────────────────────

  Future<AttendanceModel> getAttendance({
    required String uid,
    required DateTime date,
  }) async {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    final snap = await _firestore
        .collection(_attendanceCollection)
        .doc(docId)
        .get();

    if (!snap.exists) {
      return AttendanceModel.absent(studentId: uid, date: dateKey);
    }

    return AttendanceModel.fromMap(snap.data()!, docId);
  }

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

  Stream<AttendanceModel> attendanceStream({
    required String uid,
    required DateTime date,
  }) {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    return _firestore
        .collection(_attendanceCollection)
        .doc(docId)
        .snapshots()
        .map((snap) {
          if (!snap.exists) {
            return AttendanceModel.absent(studentId: uid, date: dateKey);
          }
          return AttendanceModel.fromMap(snap.data()!, docId);
        });
  }

  // ─────────────────────────────────────
  // MARK ATTENDANCE WITH COUNTER UPDATE
  // Uses Firestore transaction to atomically:
  // 1. Update attendance document
  // 2. Update daily_counts document
  // Both succeed or both fail — data stays consistent
  // ─────────────────────────────────────
  Future<void> markAttendance({
    required String uid,
    required DateTime date,
    required bool lunch,
    required bool dinner,
    required bool isOnline,
  }) async {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    final attendanceRef = _firestore
        .collection(_attendanceCollection)
        .doc(docId);
    final countsRef = _firestore.collection(_countsCollection).doc(dateKey);

    // Run as a transaction — atomic update
    await _firestore.runTransaction((transaction) async {
      // Read current attendance state
      final currentSnap = await transaction.get(attendanceRef);
      final bool wasLunch = currentSnap.exists
          ? (currentSnap.data()?['lunch'] ?? false)
          : false;
      final bool wasDinner = currentSnap.exists
          ? (currentSnap.data()?['dinner'] ?? false)
          : false;

      // Write updated attendance
      transaction.set(attendanceRef, {
        'studentId': uid,
        'date': dateKey,
        'lunch': lunch,
        'dinner': dinner,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update daily_counts using array operations
      // FieldValue.arrayUnion adds uid if not present
      // FieldValue.arrayRemove removes uid if present
      final Map<String, dynamic> countUpdates = {};

      if (lunch && !wasLunch) {
        countUpdates['lunchStudentIds'] = FieldValue.arrayUnion([uid]);
      } else if (!lunch && wasLunch) {
        countUpdates['lunchStudentIds'] = FieldValue.arrayRemove([uid]);
      }

      if (dinner && !wasDinner) {
        countUpdates['dinnerStudentIds'] = FieldValue.arrayUnion([uid]);
      } else if (!dinner && wasDinner) {
        countUpdates['dinnerStudentIds'] = FieldValue.arrayRemove([uid]);
      }

      if (countUpdates.isNotEmpty) {
        countUpdates['date'] = dateKey;
        countUpdates['lastUpdated'] = FieldValue.serverTimestamp();
        transaction.set(countsRef, countUpdates, SetOptions(merge: true));
      }
    });

    // Track pending sync
    if (!isOnline) {
      await _addPendingSync(docId);
    } else {
      await _removePendingSync(docId);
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

  Future<bool> isPendingSync(String docId) async {
    final pending = await getPendingSyncDocs();
    return pending.contains(docId);
  }
}
