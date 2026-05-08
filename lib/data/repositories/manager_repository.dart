import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/meal_count_model.dart';
import '../../core/utils/date_utils.dart';

class ManagerRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─────────────────────────────────────
  // FETCH TODAY'S MEAL COUNTS
  // Queries all attendance docs for today
  // Joins with users collection for names
  // ─────────────────────────────────────
  Future<MealCountModel> getTodayMealCounts(DateTime today) async {
    final dateKey = MessDateUtils.toDateKey(today);

    // Step 1 — Query all attendance records for today
    final attendanceSnap = await _firestore
        .collection('attendance')
        .where('date', isEqualTo: dateKey)
        .get();

    if (attendanceSnap.docs.isEmpty) {
      return MealCountModel.empty(dateKey);
    }

    // Step 2 — Separate lunch and dinner students
    final List<String> lunchStudentIds = [];
    final List<String> dinnerStudentIds = [];

    for (final doc in attendanceSnap.docs) {
      final data = doc.data();
      final studentId = data['studentId'] as String? ?? '';
      final hasLunch = data['lunch'] as bool? ?? false;
      final hasDinner = data['dinner'] as bool? ?? false;

      if (hasLunch) lunchStudentIds.add(studentId);
      if (hasDinner) dinnerStudentIds.add(studentId);
    }

    // Step 3 — Fetch all unique student names
    final allIds = {...lunchStudentIds, ...dinnerStudentIds}.toList();
    final Map<String, StudentMealInfo> studentInfoMap =
        await _fetchStudentInfos(allIds);

    // Step 4 — Build student lists
    final lunchStudents =
        lunchStudentIds
            .map((id) => studentInfoMap[id])
            .whereType<StudentMealInfo>()
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    final dinnerStudents =
        dinnerStudentIds
            .map((id) => studentInfoMap[id])
            .whereType<StudentMealInfo>()
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    return MealCountModel(
      date: dateKey,
      lunchCount: lunchStudents.length,
      dinnerCount: dinnerStudents.length,
      lunchStudents: lunchStudents,
      dinnerStudents: dinnerStudents,
    );
  }

  // ─────────────────────────────────────
  // FETCH WEEK SUMMARY (counts only)
  // Returns count for each day Mon–Sun
  // ─────────────────────────────────────
  Future<List<DayCountSummary>> getWeekSummary(List<DateTime> weekDays) async {
    final List<DayCountSummary> summaries = [];

    // Batch fetch all days in parallel
    final futures = weekDays.map((date) => _getDayCount(date));
    final results = await Future.wait(futures);

    for (int i = 0; i < weekDays.length; i++) {
      summaries.add(results[i]);
    }

    return summaries;
  }

  Future<DayCountSummary> _getDayCount(DateTime date) async {
    final dateKey = MessDateUtils.toDateKey(date);

    final snap = await _firestore
        .collection('attendance')
        .where('date', isEqualTo: dateKey)
        .get();

    int lunchCount = 0;
    int dinnerCount = 0;

    for (final doc in snap.docs) {
      final data = doc.data();
      if (data['lunch'] == true) lunchCount++;
      if (data['dinner'] == true) dinnerCount++;
    }

    return DayCountSummary(
      date: dateKey,
      dateTime: date,
      lunchCount: lunchCount,
      dinnerCount: dinnerCount,
    );
  }

  // ─────────────────────────────────────
  // HELPER — Fetch student info by UIDs
  // Batches in groups of 10 (Firestore limit)
  // ─────────────────────────────────────
  Future<Map<String, StudentMealInfo>> _fetchStudentInfos(
    List<String> uids,
  ) async {
    final Map<String, StudentMealInfo> result = {};

    if (uids.isEmpty) return result;

    // Firestore 'whereIn' supports max 10 items per query
    // Split into chunks of 10
    final chunks = <List<String>>[];
    for (int i = 0; i < uids.length; i += 10) {
      chunks.add(uids.sublist(i, i + 10 > uids.length ? uids.length : i + 10));
    }

    for (final chunk in chunks) {
      final snap = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final doc in snap.docs) {
        final data = doc.data();
        result[doc.id] = StudentMealInfo(
          studentId: doc.id,
          name: data['name'] ?? 'Unknown',
          rollNumber: data['rollNumber'] ?? '—',
        );
      }
    }

    return result;
  }
}
