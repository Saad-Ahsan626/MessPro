import 'package:cloud_firestore/cloud_firestore.dart';

enum MealType { lunch, dinner }

class CutoffUtils {
  CutoffUtils._();

  // Lunch cutoff: 10:00 AM (1.5 hours before 11:30 AM serving)
  static const int lunchCutoffHour = 10;
  static const int lunchCutoffMinute = 0;

  // Dinner cutoff: 5:00 PM (1.5 hours before 6:30 PM serving)
  static const int dinnerCutoffHour = 17;
  static const int dinnerCutoffMinute = 0;

  /// Fetches server time from Firestore to prevent device clock manipulation
  /// We write a server timestamp and read it back — this gives us true server time
  static Future<DateTime> getServerTime() async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Write a server timestamp to a temp doc
      final ref = firestore.collection('server_time').doc('current');
      await ref.set({'timestamp': FieldValue.serverTimestamp()});

      // Read it back immediately
      final snap = await ref.get();
      final ts = snap.data()?['timestamp'] as Timestamp?;

      if (ts != null) return ts.toDate();
    } catch (_) {}

    // Fallback to device time only if Firestore fails
    return DateTime.now();
  }

  /// Returns true if marking is still OPEN for the given meal on the given date
  static bool isMarkingOpen({
    required DateTime serverTime,
    required DateTime date,
    required MealType meal,
  }) {
    final today = DateTime(
      serverTime.year,
      serverTime.month,
      serverTime.day,
    );
    final targetDay = DateTime(date.year, date.month, date.day);

    // Past days are always locked
    if (targetDay.isBefore(today)) return false;

    // Future days are always open
    if (targetDay.isAfter(today)) return true;

    // Today — check against cutoff time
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

  /// Returns a human readable cutoff label
  static String cutoffLabel(MealType meal) {
    if (meal == MealType.lunch) return 'Closed at 10:00 AM';
    return 'Closed at 5:00 PM';
  }
}