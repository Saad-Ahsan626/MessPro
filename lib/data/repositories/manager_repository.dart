import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/meal_count_model.dart';
import '../../core/utils/date_utils.dart';
import '../../core/services/cache_service.dart';

class ManagerRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─────────────────────────────────────
  // GET TODAY'S MEAL COUNTS
  // Reads from daily_counts document first (1 read)
  // Falls back to full attendance query if no counter exists
  // ─────────────────────────────────────
  Future<MealCountModel> getTodayMealCounts(DateTime today) async {
    final dateKey = MessDateUtils.toDateKey(today);

    // Step 1 — Try reading from daily_counts (1 read only)
    final counterDoc = await _firestore
        .collection('daily_counts')
        .doc(dateKey)
        .get();

    if (counterDoc.exists) {
      final data = counterDoc.data()!;
      final lunchIds = List<String>.from(data['lunchStudentIds'] ?? []);
      final dinnerIds = List<String>.from(data['dinnerStudentIds'] ?? []);

      // Step 2 — Get student names from cache
      final studentInfoMap = await _getStudentInfosFromCache(
        {...lunchIds, ...dinnerIds}.toList(),
      );

      final lunchStudents =
          lunchIds
              .map((id) => studentInfoMap[id])
              .whereType<StudentMealInfo>()
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

      final dinnerStudents =
          dinnerIds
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

    // Fallback — no counter doc yet (first time today)
    return MealCountModel.empty(dateKey);
  }

  // ─────────────────────────────────────
  // GET WEEK SUMMARY
  // Prefers integer count fields (lightweight)
  // Falls back to array.length for old data
  // ─────────────────────────────────────
  Future<List<DayCountSummary>> getWeekSummary(List<DateTime> weekDays) async {
    final dateKeys = weekDays.map(MessDateUtils.toDateKey).toList();

    // Batch fetch all 7 counter docs in parallel
    final futures = dateKeys.map(
      (key) => _firestore.collection('daily_counts').doc(key).get(),
    );
    final snaps = await Future.wait(futures);

    return _buildSummaries(weekDays, dateKeys, snaps);
  }

  // ─────────────────────────────────────
  // STREAM — Real-time today's meal counts
  // Manager sees live updates as students mark
  // ─────────────────────────────────────
  Stream<MealCountModel> todayMealCountStream(DateTime today) {
    final dateKey = MessDateUtils.toDateKey(today);

    return _firestore
        .collection('daily_counts')
        .doc(dateKey)
        .snapshots()
        .asyncMap((snap) async {
          if (!snap.exists) return MealCountModel.empty(dateKey);

          final data = snap.data()!;
          final lunchIds = List<String>.from(data['lunchStudentIds'] ?? []);
          final dinnerIds = List<String>.from(data['dinnerStudentIds'] ?? []);

          final studentInfoMap = await _getStudentInfosFromCache(
            {...lunchIds, ...dinnerIds}.toList(),
          );

          final lunchStudents = lunchIds
              .map((id) => studentInfoMap[id])
              .whereType<StudentMealInfo>()
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          final dinnerStudents = dinnerIds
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
        });
  }

  // ─────────────────────────────────────
  // STREAM — Real-time week summary
  // Uses integer count fields (no array download)
  // Falls back to array.length for old docs
  // ─────────────────────────────────────
  Stream<List<DayCountSummary>> weekSummaryStream(List<DateTime> weekDays) {
    final dateKeys = weekDays.map(MessDateUtils.toDateKey).toList();

    // Create 7 individual doc streams and combine them
    final streams = <Stream<DocumentSnapshot<Map<String, dynamic>>>>[];
    for (final key in dateKeys) {
      streams.add(
        _firestore.collection('daily_counts').doc(key).snapshots(),
      );
    }

    // Combine all 7 streams — emits whenever any day changes
    return _combineDocStreams(streams).map((snaps) {
      return _buildSummaries(weekDays, dateKeys, snaps);
    });
  }

  // ─────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────

  /// Extracts counts from doc snapshots.
  /// Prefers integer count fields; falls back to array.length.
  List<DayCountSummary> _buildSummaries(
    List<DateTime> weekDays,
    List<String> dateKeys,
    List<DocumentSnapshot<Map<String, dynamic>>> snaps,
  ) {
    final List<DayCountSummary> summaries = [];

    for (int i = 0; i < weekDays.length; i++) {
      final snap = snaps[i];
      int lunchCount = 0;
      int dinnerCount = 0;

      if (snap.exists) {
        final data = snap.data()!;
        // Prefer integer fields (lightweight, no array download needed)
        // Fall back to array.length for docs written before the migration
        lunchCount = (data['lunchCount'] as int?) ??
            (data['lunchStudentIds'] as List?)?.length ?? 0;
        dinnerCount = (data['dinnerCount'] as int?) ??
            (data['dinnerStudentIds'] as List?)?.length ?? 0;
      }

      summaries.add(
        DayCountSummary(
          date: dateKeys[i],
          dateTime: weekDays[i],
          lunchCount: lunchCount,
          dinnerCount: dinnerCount,
        ),
      );
    }

    return summaries;
  }

  /// Combines multiple document snapshot streams into a single stream
  /// that emits a list of the latest snapshot from each.
  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> _combineDocStreams(
    List<Stream<DocumentSnapshot<Map<String, dynamic>>>> streams,
  ) {
    // Store latest snapshot from each stream
    final latestSnaps = List<DocumentSnapshot<Map<String, dynamic>>?>.filled(
      streams.length,
      null,
    );

    // Use a broadcast controller to merge all streams
    late final controller =
        StreamController<List<DocumentSnapshot<Map<String, dynamic>>>>();
    final subscriptions = <StreamSubscription>[];

    for (int i = 0; i < streams.length; i++) {
      subscriptions.add(
        streams[i].listen(
          (snap) {
            latestSnaps[i] = snap;
            // Only emit when we have all 7 snapshots
            if (latestSnaps.every((s) => s != null)) {
              controller.add(latestSnaps.cast<DocumentSnapshot<Map<String, dynamic>>>());
            }
          },
          // Forward any stream error to the controller so the UI
          // can surface it via StreamProvider's error state
          onError: controller.addError,
        ),
      );
    }

    controller.onCancel = () {
      for (final sub in subscriptions) {
        sub.cancel();
      }
    };

    return controller.stream;
  }

  // ─────────────────────────────────────
  // GET STUDENT INFOS — WITH CACHE
  // First checks local SharedPreferences cache
  // Only fetches from Firestore if cache miss
  // Cache valid for 24 hours
  // ─────────────────────────────────────
  Future<Map<String, StudentMealInfo>> _getStudentInfosFromCache(
    List<String> uids,
  ) async {
    if (uids.isEmpty) return {};

    // Try cache first
    final cachedNames = await CacheService.getStudentNames();

    if (cachedNames != null) {
      // Check if all requested UIDs are in cache
      final allCached = uids.every((uid) => cachedNames.containsKey(uid));

      if (allCached) {
        // Perfect — use cache entirely, zero Firestore reads.
        // Build result from only the *requested* UIDs, not the entire cache.
        return Map.fromEntries(
          uids.map((uid) {
            final data = cachedNames[uid]!;
            return MapEntry(
              uid,
              StudentMealInfo(
                studentId: uid,
                name: data['name'] ?? 'Unknown',
                rollNumber: data['rollNumber'] ?? '—',
              ),
            );
          }),
        );
      }
    }

    // Cache miss or incomplete — fetch from Firestore
    final result = await _fetchAndCacheStudentInfos(uids);
    return result;
  }

  Future<Map<String, StudentMealInfo>> _fetchAndCacheStudentInfos(
    List<String> uids,
  ) async {
    final Map<String, StudentMealInfo> result = {};
    final Map<String, Map<String, String>> cacheData = {};

    // Load existing cache to merge with new data
    final existing = await CacheService.getStudentNames() ?? {};
    cacheData.addAll(existing);

    // Fetch missing UIDs in chunks of 10
    final missingUids = uids
        .where((uid) => !existing.containsKey(uid))
        .toList();

    final chunks = <List<String>>[];
    for (int i = 0; i < missingUids.length; i += 10) {
      chunks.add(
        missingUids.sublist(
          i,
          i + 10 > missingUids.length ? missingUids.length : i + 10,
        ),
      );
    }

    for (final chunk in chunks) {
      final snap = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final doc in snap.docs) {
        final data = doc.data();
        final info = StudentMealInfo(
          studentId: doc.id,
          name: data['name'] ?? 'Unknown',
          rollNumber: data['rollNumber'] ?? '—',
        );
        result[doc.id] = info;
        cacheData[doc.id] = {'name': info.name, 'rollNumber': info.rollNumber};
      }
    }

    // Add cached entries to result
    for (final uid in uids) {
      if (!result.containsKey(uid) && existing.containsKey(uid)) {
        result[uid] = StudentMealInfo(
          studentId: uid,
          name: existing[uid]!['name'] ?? 'Unknown',
          rollNumber: existing[uid]!['rollNumber'] ?? '—',
        );
      }
    }

    // Save updated cache
    await CacheService.saveStudentNames(cacheData);

    return result;
  }

  // ─────────────────────────────────────
  // REFRESH NAME CACHE MANUALLY
  // Manager can force refresh from Firestore
  // ─────────────────────────────────────
  Future<void> refreshStudentNamesCache() async {
    await CacheService.clearStudentNames();

    // Fetch all active students
    final snap = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'student')
        .where('isActive', isEqualTo: true)
        .get();

    final Map<String, Map<String, String>> cacheData = {};

    for (final doc in snap.docs) {
      final data = doc.data();
      cacheData[doc.id] = {
        'name': data['name'] ?? 'Unknown',
        'rollNumber': data['rollNumber'] ?? '—',
      };
    }

    await CacheService.saveStudentNames(cacheData);
  }
}
