// weekly_day_tile.dart — RETIRED
//
// This widget was designed to show a single day row (lunch + dinner toggles)
// in a dedicated Weekly View screen.
//
// WHY IT WAS REMOVED:
// ─────────────────────────────────────────────────────────────────
// • The student_home_screen already renders all 7 days of the current week
//   using the internal _DayCard + _MealToggle widgets, so a separate
//   WeeklyDayTile widget was fully redundant.
//
// • The tile used the legacy AttendanceModel? type (old per-day model),
//   while the architecture has since migrated to WeeklyAttendanceModel
//   with DayAttendance entries. Keeping it would spread type confusion.
//
// • The WeeklyViewScreen that consumed this tile was also retired for the
//   same reason (see weekly_view_screen.dart).
//
// IF YOU EVER NEED A STANDALONE WEEKLY VIEW AGAIN:
// ─────────────────────────────────────────────────────────────────
// • Use DayAttendance (from attendance_model.dart) as the data type, not AttendanceModel.
// • Wire it to weeklyAttendanceStreamProvider, which already provides the
//   full WeeklyAttendanceModel for the current week.
// • Re-add the GoRoute('/student/weekly') in app_router.dart.