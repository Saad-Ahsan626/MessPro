import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attendance_model.dart';
import '../../core/utils/date_utils.dart';

class AttendanceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collection = 'attendance';
  static const String _pendingSyncKey = 'pending_sync_docs';

  // ─────────────────────────────────────
  // CORE READ OPERATIONS
  // ─────────────────────────────────────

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

  Future<Map<String, AttendanceModel>> getWeekAttendance({
    required String uid,
    required List<DateTime> weekDays,
  }) async {
    final Map<String, AttendanceModel> result = {};
    final futures = weekDays.map((date) => getAttendance(uid: uid, date: date));
    final records = await Future.wait(futures);

    for (int i = 0; i < weekDays.length; i++) {
      final key = MessDateUtils.toDateKey(weekDays[i]);
      result[key] = records[i];
    }

    return result;
  }

  /// Real-time stream for today's attendance
  Stream<AttendanceModel> attendanceStream({
    required String uid,
    required DateTime date,
  }) {
    final docId = MessDateUtils.attendanceDocId(uid, date);
    final dateKey = MessDateUtils.toDateKey(date);

    return _firestore
        .collection(_collection)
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
  // CORE WRITE OPERATIONS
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

    final model = AttendanceModel(
      docId: docId,
      studentId: uid,
      date: dateKey,
      lunch: lunch,
      dinner: dinner,
    );

    // Write to Firestore — works offline too due to persistence
    // Firestore queues the write and syncs when back online
    await _firestore
        .collection(_collection)
        .doc(docId)
        .set(model.toMap(), SetOptions(merge: true));

    // Track pending sync state locally
    if (!isOnline) {
      await _addPendingSync(docId);
    } else {
      await _removePendingSync(docId);
    }
  }

  // ─────────────────────────────────────
  // PENDING SYNC REGISTRY
  // Uses SharedPreferences to track which
  // docs were written while offline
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

  /// Returns list of docIds that are pending sync
  Future<List<String>> getPendingSyncDocs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_pendingSyncKey) ?? [];
  }

  /// Called when app comes back online — clears all pending sync flags
  Future<void> clearAllPendingSync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingSyncKey);
  }

  /// Returns true if a specific doc is pending sync
  Future<bool> isPendingSync(String docId) async {
    final pending = await getPendingSyncDocs();
    return pending.contains(docId);
  }
}