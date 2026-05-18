import 'package:cloud_firestore/cloud_firestore.dart';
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
  // ─────────────────────────────────────
  static Future<DateTime> getServerTime() async {
    try {
      final cachedOffset = await CacheService.getServerTimeOffset();

      if (cachedOffset != null) {
        return DateTime.now().add(Duration(milliseconds: cachedOffset));
      }

      final firestore = FirebaseFirestore.instance;
      final ref = firestore.collection('server_time').doc('current');
      await ref.set({'timestamp': FieldValue.serverTimestamp()});

      final snap = await ref.get();
      final ts = snap.data()?['timestamp'] as Timestamp?;

      if (ts != null) {
        final serverTime = ts.toDate();
        final offset =
            serverTime.millisecondsSinceEpoch -
            DateTime.now().millisecondsSinceEpoch;
        await CacheService.saveServerTimeOffset(offset);
        return serverTime;
      }
    } catch (_) {}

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
