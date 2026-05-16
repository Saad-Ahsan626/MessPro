import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/meal_count_model.dart';
import '../data/repositories/manager_repository.dart';
import '../core/utils/date_utils.dart';

final managerRepositoryProvider = Provider<ManagerRepository>((ref) {
  return ManagerRepository();
});

final managerWeekDaysProvider = Provider<List<DateTime>>((ref) {
  return MessDateUtils.currentWeekDays(DateTime.now());
});

// Today's counts — reads from daily_counts (1 doc = 1 read)
final todayMealCountProvider = FutureProvider<MealCountModel>((ref) async {
  final repo = ref.watch(managerRepositoryProvider);
  return repo.getTodayMealCounts(DateTime.now());
});

// Week summary — reads 7 daily_count docs (7 reads total)
final weekSummaryProvider = FutureProvider<List<DayCountSummary>>((ref) async {
  final repo = ref.watch(managerRepositoryProvider);
  final weekDays = ref.watch(managerWeekDaysProvider);
  return repo.getWeekSummary(weekDays);
});

// Last refresh time
final lastRefreshTimeProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});

// Name cache refresh notifier
class NameCacheNotifier extends StateNotifier<AsyncValue<void>> {
  final ManagerRepository _repo;

  NameCacheNotifier(this._repo) : super(const AsyncValue.data(null));

  Future<void> refreshCache() async {
    state = const AsyncValue.loading();
    try {
      await _repo.refreshStudentNamesCache();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final nameCacheNotifierProvider =
    StateNotifierProvider<NameCacheNotifier, AsyncValue<void>>((ref) {
      return NameCacheNotifier(ref.watch(managerRepositoryProvider));
    });
