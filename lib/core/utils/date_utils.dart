class MessDateUtils {
  MessDateUtils._();

  /// Returns date string in yyyy-MM-dd format — used as Firestore keys
  static String toDateKey(DateTime date) {
    final y = date.year.toString();
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns the attendance document ID for a student on a given date
  /// Format: {uid}_{yyyy-MM-dd}
  static String attendanceDocId(String uid, DateTime date) {
    return '${uid}_${toDateKey(date)}';
  }

  /// Returns Monday of the current week
  static DateTime mondayOfCurrentWeek(DateTime date) {
    final weekday = date.weekday; // Monday = 1, Sunday = 7
    return DateTime(date.year, date.month, date.day - (weekday - 1));
  }

  /// Returns all 7 days of current week (Mon to Sun)
  static List<DateTime> currentWeekDays(DateTime today) {
    final monday = mondayOfCurrentWeek(today);
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  /// Returns display label like "Mon 04" for a date
  static String dayLabel(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final day = days[date.weekday - 1];
    final d = date.day.toString().padLeft(2, '0');
    return '$day $d';
  }

  /// Returns full display like "Monday, 4 May 2026"
  static String fullDateLabel(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday'
    ];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Check if two dates are the same calendar day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Check if a date is in the past (before today)
  static bool isPastDay(DateTime date, DateTime today) {
    final d = DateTime(date.year, date.month, date.day);
    final t = DateTime(today.year, today.month, today.day);
    return d.isBefore(t);
  }
}