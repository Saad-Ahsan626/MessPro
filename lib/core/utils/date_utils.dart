class MessDateUtils {
  MessDateUtils._();

  /// Returns date string in yyyy-MM-dd format
  static String toDateKey(DateTime date) {
    final y = date.year.toString();
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns ISO 8601 week number for a given date.
  /// Week 1 = week containing the first Thursday of the year.
  /// Weeks start on Monday. Handles year-boundary edge cases correctly
  /// (e.g., Dec 29 may be week 1 of the next year).
  static int weekNumber(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    // Find the Thursday of this ISO week (Mon=1 … Sun=7)
    // Adding (DateTime.thursday - weekday) shifts correctly for all days,
    // including negative offsets (Fri/Sat/Sun go back to their week's Thursday)
    final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
    // January 1st of the ISO year that owns this Thursday
    final yearStart = DateTime(thursday.year, 1, 1);
    // Number of full weeks elapsed since Jan 1 of that year
    return ((thursday.difference(yearStart).inDays) / 7).floor() + 1;
  }

  /// Returns the ISO 8601 year that "owns" the given date.
  /// This is the calendar year of the Thursday of the date's ISO week.
  /// Differs from date.year only for days in the year-boundary week
  /// (e.g., Dec 29, 2025 is in ISO week 1 of 2026 → returns 2026).
  static int isoYearOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
    return thursday.year;
  }

  /// Returns attendance document ID for weekly structure.
  /// Format: {uid}_W{weekNumber}_{isoYear}
  /// Uses the ISO year (Thursday's year) so that year-boundary weeks
  /// consistently map to a single document.
  static String weeklyAttendanceDocId(String uid, DateTime date) {
    final week = weekNumber(date);
    final year = isoYearOf(date); // ISO year, not calendar year
    return '${uid}_W${week}_$year';
  }

  /// Legacy per-day doc ID — kept for daily_counts reference
  static String attendanceDocId(String uid, DateTime date) {
    return '${uid}_${toDateKey(date)}';
  }

  /// Returns Monday of the current week
  static DateTime mondayOfCurrentWeek(DateTime date) {
    final weekday = date.weekday;
    return DateTime(date.year, date.month, date.day - (weekday - 1));
  }

  /// Returns all 7 days Mon–Sun of current week
  static List<DateTime> currentWeekDays(DateTime today) {
    final monday = mondayOfCurrentWeek(today);
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  /// Returns day label like "Mon 04"
  static String dayLabel(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final day = days[date.weekday - 1];
    final d = date.day.toString().padLeft(2, '0');
    return '$day $d';
  }

  /// Returns full display like "Monday, 4 May 2026"
  static String fullDateLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return '${days[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year}';
  }

  /// Check if two dates are same calendar day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Check if date is before today
  static bool isPastDay(DateTime date, DateTime today) {
    final d = DateTime(date.year, date.month, date.day);
    final t = DateTime(today.year, today.month, today.day);
    return d.isBefore(t);
  }

  /// Day name from weekday int
  static String fullDayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[weekday - 1];
  }

  /// Short day name from weekday int
  static String shortDayName(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[weekday - 1];
  }
}
