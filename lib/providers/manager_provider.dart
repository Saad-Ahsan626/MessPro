import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/meal_count_model.dart';
import '../data/repositories/manager_repository.dart';
import '../core/utils/date_utils.dart';
import 'attendance_provider.dart'; // for serverTimeProvider

final managerRepositoryProvider = Provider<ManagerRepository>((ref) {
  return ManagerRepository();
});

// Reactive week days — rebuilds when serverTimeProvider is invalidated
// so the manager doesn't see a stale week after the app crosses midnight.
final managerWeekDaysProvider = Provider<List<DateTime>>((ref) {
  final serverTime = ref.watch(serverTimeProvider);
  final now = serverTime.asData?.value ?? DateTime.now();
  return MessDateUtils.currentWeekDays(now);
});

// Today's counts — real-time stream from daily_counts doc.
// Watches serverTimeProvider so "today" stays correct across midnight.
final todayMealCountProvider = StreamProvider<MealCountModel>((ref) {
  final serverTime = ref.watch(serverTimeProvider);
  final now = serverTime.asData?.value ?? DateTime.now();
  final repo = ref.watch(managerRepositoryProvider);
  return repo.todayMealCountStream(now);
});

// Week summary — real-time stream from 7 daily_count docs
// Uses lightweight integer count fields when available
final weekSummaryProvider = StreamProvider<List<DayCountSummary>>((ref) {
  final repo = ref.watch(managerRepositoryProvider);
  final weekDays = ref.watch(managerWeekDaysProvider);
  return repo.weekSummaryStream(weekDays);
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
