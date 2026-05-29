import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../services/cache_service.dart';

enum MealType { lunch, dinner }

class CutoffUtils {
  CutoffUtils._();

  // ─────────────────────────────────────
  // CUTOFF RULE
  // Any day (lunch OR dinner) locks at
  // 11:59 PM of the PREVIOUS day.
  //
  // Examples:
  // Tuesday lunch → locks Monday 11:59 PM
  // Tuesday dinner → locks Monday 11:59 PM
  // Monday lunch → locks Sunday 11:59 PM
  // Monday dinner → locks Sunday 11:59 PM
  //
  // Once midnight passes for a day →
  // that day is permanently locked.
  // No changes allowed even if meal
  // hasn't started yet.
  // ─────────────────────────────────────

  static const int cutoffHour = 23;
  static const int cutoffMinute = 59;

  // ─────────────────────────────────────
  // SERVER TIME WITH OFFSET CACHE
  // Read-first strategy: avoids write storm
  // when many users open the app at once.
  //
  // 1. Check local cache (0 Firestore ops)
  // 2. Read shared doc — if recent, use it
  //    (1 read, 0 writes)
  // 3. Only write if doc is stale/missing
  //    (1 write + 1 read — rare)
  // ─────────────────────────────────────
  static const int _staleThresholdMinutes = 5;

  static Future<DateTime> getServerTime() async {
    try {
      // Step 1 — Try local cache first (zero Firestore ops)
      final cachedOffset = await CacheService.getServerTimeOffset();
      if (cachedOffset != null) {
        return DateTime.now().add(Duration(milliseconds: cachedOffset));
      }

      // Step 2 — Read the shared doc (1 read, 0 writes)
      final firestore = FirebaseFirestore.instance;
      final ref = firestore.collection('server_time').doc('current');
      final snap = await ref.get(const GetOptions(source: Source.server));

      if (snap.exists) {
        final ts = snap.data()?['timestamp'] as Timestamp?;
        if (ts != null) {
          final serverTime = ts.toDate();
          final docAge = DateTime.now().difference(serverTime).inMinutes.abs();

          // If the doc was written recently by another user, reuse it
          if (docAge < _staleThresholdMinutes) {
            final offset =
                serverTime.millisecondsSinceEpoch -
                DateTime.now().millisecondsSinceEpoch;
            await CacheService.saveServerTimeOffset(offset);
            return serverTime;
          }
        }
      }

      // Step 3 — Doc is stale or missing → write + read (rare)
      await ref.set({'timestamp': FieldValue.serverTimestamp()});
      final freshSnap = await ref.get();
      final freshTs = freshSnap.data()?['timestamp'] as Timestamp?;

      if (freshTs != null) {
        final serverTime = freshTs.toDate();
        final offset =
            serverTime.millisecondsSinceEpoch -
            DateTime.now().millisecondsSinceEpoch;
        await CacheService.saveServerTimeOffset(offset);
        return serverTime;
      }
    } catch (e, st) {
      // Log the error so developers can diagnose server-time issues.
      // Falling back to device time — cutoff checks may be inaccurate
      // if the device clock is significantly skewed.
      debugPrint('[CutoffUtils] getServerTime() failed: $e\n$st');
    }

    return DateTime.now();
  }


  // ─────────────────────────────────────
  // CORE LOGIC — Is marking open?
  //
  // A day is OPEN for marking if:
  // server time < 11:59 PM of the day BEFORE the target day
  //
  // A day is LOCKED if:
  // server time >= 11:59 PM of the previous day
  // (i.e. midnight has passed for that target day)
  //
  // MealType parameter kept for API compatibility
  // but both lunch and dinner use same rule
  // ─────────────────────────────────────
  static bool isMarkingOpen({
    required DateTime serverTime,
    required DateTime date,
    required MealType meal,
  }) {
    // Strip time from target date — work with calendar day only
    final targetDay = DateTime(date.year, date.month, date.day);

    // The cutoff moment = 11:59 PM of the day BEFORE targetDay
    final previousDay = targetDay.subtract(const Duration(days: 1));

    final cutoffMoment = DateTime(
      previousDay.year,
      previousDay.month,
      previousDay.day,
      cutoffHour, // 23
      cutoffMinute, // 59
      0,
    );

    // Marking is open only if server time is BEFORE cutoff
    return serverTime.isBefore(cutoffMoment);
  }

  // ─────────────────────────────────────
  // HUMAN READABLE CUTOFF LABEL
  // Shown on locked day cards
  // ─────────────────────────────────────
  static String cutoffLabel(DateTime date, MealType meal) {
    final targetDay = DateTime(date.year, date.month, date.day);
    final previousDay = targetDay.subtract(const Duration(days: 1));

    // Get day name of previous day
    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final prevDayName = dayNames[previousDay.weekday - 1];

    return 'Closed since $prevDayName 11:59 PM';
  }

  // ─────────────────────────────────────
  // HELPER — Returns the exact cutoff
  // DateTime for a given target date
  // Useful for countdown timer (future)
  // ─────────────────────────────────────
  static DateTime cutoffMomentFor(DateTime date) {
    final targetDay = DateTime(date.year, date.month, date.day);
    final previousDay = targetDay.subtract(const Duration(days: 1));

    return DateTime(
      previousDay.year,
      previousDay.month,
      previousDay.day,
      cutoffHour,
      cutoffMinute,
      0,
    );
  }

  // ─────────────────────────────────────
  // HELPER — Time remaining until cutoff
  // Returns null if already past cutoff
  // Useful for countdown timer (future)
  // ─────────────────────────────────────
  static Duration? timeUntilCutoff({
    required DateTime serverTime,
    required DateTime date,
  }) {
    final cutoff = cutoffMomentFor(date);
    if (serverTime.isAfter(cutoff)) return null;
    return cutoff.difference(serverTime);
  }
}
