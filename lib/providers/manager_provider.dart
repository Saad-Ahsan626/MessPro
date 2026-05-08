import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/meal_count_model.dart';
import '../data/repositories/manager_repository.dart';
import '../core/utils/date_utils.dart';

// Repository provider
final managerRepositoryProvider = Provider<ManagerRepository>((ref) {
  return ManagerRepository();
});

// Current week days (reuse same provider logic)
final managerWeekDaysProvider = Provider<List<DateTime>>((ref) {
  return MessDateUtils.currentWeekDays(DateTime.now());
});

// ─────────────────────────────────────
// TODAY'S MEAL COUNTS
// Auto-refreshes every 5 seconds
// Uses a ticker to invalidate the provider
// ─────────────────────────────────────
final todayMealCountProvider = FutureProvider<MealCountModel>((ref) async {
  // Auto-refresh every 5 seconds
  // We use a periodic timer that invalidates this provider
  ref.onDispose(() {});

  final repo = ref.watch(managerRepositoryProvider);
  return repo.getTodayMealCounts(DateTime.now());
});

// Auto-refresh notifier — invalidates todayMealCountProvider every 5 seconds
class AutoRefreshNotifier extends StateNotifier<int> {
  AutoRefreshNotifier(Ref ref) : super(0) {
    _startTimer(ref);
  }

  void _startTimer(Ref ref) async {
    while (mounted) {
      await Future.delayed(const Duration(seconds: 5));
      if (!mounted) break;
      state = state + 1; // increment tick
      ref.invalidate(todayMealCountProvider);
      ref.invalidate(weekSummaryProvider);
    }
  }
}

final autoRefreshProvider = StateNotifierProvider<AutoRefreshNotifier, int>((
  ref,
) {
  return AutoRefreshNotifier(ref);
});

// ─────────────────────────────────────
// WEEK SUMMARY
// Counts for each day Mon–Sun
// ─────────────────────────────────────
final weekSummaryProvider = FutureProvider<List<DayCountSummary>>((ref) async {
  final repo = ref.watch(managerRepositoryProvider);
  final weekDays = ref.watch(managerWeekDaysProvider);
  return repo.getWeekSummary(weekDays);
});

// Last refresh time — displayed in UI
final lastRefreshTimeProvider = StateProvider<DateTime>((ref) {
  ref.watch(autoRefreshProvider); // rebuild when ticker ticks
  return DateTime.now();
});
