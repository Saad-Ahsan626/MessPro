import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/meal_count_model.dart';
import '../data/repositories/manager_repository.dart';
import '../core/utils/date_utils.dart';

// Repository provider
final managerRepositoryProvider = Provider<ManagerRepository>((ref) {
  return ManagerRepository();
});

// Week days provider
final managerWeekDaysProvider = Provider<List<DateTime>>((ref) {
  return MessDateUtils.currentWeekDays(DateTime.now());
});

// ─────────────────────────────────────
// TODAY'S MEAL COUNTS
// No auto-refresh — manager refreshes manually
// ─────────────────────────────────────
final todayMealCountProvider = FutureProvider<MealCountModel>((ref) async {
  final repo = ref.watch(managerRepositoryProvider);
  return repo.getTodayMealCounts(DateTime.now());
});

// ─────────────────────────────────────
// WEEK SUMMARY
// ─────────────────────────────────────
final weekSummaryProvider = FutureProvider<List<DayCountSummary>>((ref) async {
  final repo = ref.watch(managerRepositoryProvider);
  final weekDays = ref.watch(managerWeekDaysProvider);
  return repo.getWeekSummary(weekDays);
});

// Last refresh time — updated manually on each refresh
final lastRefreshTimeProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});
