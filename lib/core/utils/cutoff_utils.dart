import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/cache_service.dart';

enum MealType { lunch, dinner }

class CutoffUtils {
  CutoffUtils._();

  static const int lunchCutoffHour = 10;
  static const int lunchCutoffMinute = 0;
  static const int dinnerCutoffHour = 17;
  static const int dinnerCutoffMinute = 0;

  // ─────────────────────────────────────
  // SERVER TIME WITH OFFSET CACHE
  // First call: fetch from Firestore, save offset
  // Subsequent calls within 60 min: use cached offset
  // ─────────────────────────────────────
  static Future<DateTime> getServerTime() async {
    try {
      // Check if we have a cached offset
      final cachedOffset = await CacheService.getServerTimeOffset();

      if (cachedOffset != null) {
        // Use cached offset — no Firestore read needed
        return DateTime.now().add(Duration(milliseconds: cachedOffset));
      }

      // No cache — fetch from Firestore
      final firestore = FirebaseFirestore.instance;
      final ref = firestore.collection('server_time').doc('current');
      await ref.set({'timestamp': FieldValue.serverTimestamp()});

      final snap = await ref.get();
      final ts = snap.data()?['timestamp'] as Timestamp?;

      if (ts != null) {
        final serverTime = ts.toDate();
        // Calculate and cache offset
        final offset =
            serverTime.millisecondsSinceEpoch -
            DateTime.now().millisecondsSinceEpoch;
        await CacheService.saveServerTimeOffset(offset);
        return serverTime;
      }
    } catch (_) {}

    return DateTime.now();
  }

  static bool isMarkingOpen({
    required DateTime serverTime,
    required DateTime date,
    required MealType meal,
  }) {
    final today = DateTime(serverTime.year, serverTime.month, serverTime.day);
    final targetDay = DateTime(date.year, date.month, date.day);

    if (targetDay.isBefore(today)) return false;
    if (targetDay.isAfter(today)) return true;

    if (meal == MealType.lunch) {
      final cutoff = DateTime(
        serverTime.year,
        serverTime.month,
        serverTime.day,
        lunchCutoffHour,
        lunchCutoffMinute,
      );
      return serverTime.isBefore(cutoff);
    } else {
      final cutoff = DateTime(
        serverTime.year,
        serverTime.month,
        serverTime.day,
        dinnerCutoffHour,
        dinnerCutoffMinute,
      );
      return serverTime.isBefore(cutoff);
    }
  }

  static String cutoffLabel(MealType meal) {
    if (meal == MealType.lunch) return 'Closed at 10:00 AM';
    return 'Closed at 5:00 PM';
  }
}
