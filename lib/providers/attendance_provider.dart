import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/attendance_model.dart';
import '../data/repositories/attendance_repository.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/cutoff_utils.dart';
import 'auth_provider.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository();
});

final serverTimeProvider = FutureProvider<DateTime>((ref) async {
  return CutoffUtils.getServerTime();
});

final currentDateProvider = Provider<DateTime>((ref) {
  // This provider ensures a consistent date is used across the app.
  // It automatically invalidates itself at midnight to refresh the UI.
  final now = DateTime.now();
  final nextMidnight = DateTime(now.year, now.month, now.day + 1);
  final durationUntilMidnight = nextMidnight.difference(now);

  final timer = Timer(durationUntilMidnight, () {
    ref.invalidateSelf();
  });

  ref.onDispose(() => timer.cancel());

  return now;
});


final todayKeyProvider = Provider<String>((ref) {
  final date = ref.watch(currentDateProvider);
  return MessDateUtils.toDateKey(date);
});

final currentWeekDaysProvider = Provider<List<DateTime>>((ref) {
  final date = ref.watch(currentDateProvider);
  return MessDateUtils.currentWeekDays(date);
});

final todayAttendanceProvider = StreamProvider<AttendanceModel>((ref) {
  final userAsync = ref.watch(authUserProvider);
  final repo = ref.watch(attendanceRepositoryProvider);
  final date = ref.watch(currentDateProvider);

  return userAsync.when(
    data: (user) {
      if (user == null) {
        return Stream.value(AttendanceModel.absent(
          studentId: 'none',
          date: MessDateUtils.toDateKey(date),
        ));
      }
      return repo.attendanceStream(uid: user.uid, date: date);
    },
    // While auth is loading, we show an empty/absent state to keep UI responsive
    loading: () => Stream.value(AttendanceModel.absent(
      studentId: 'loading',
      date: MessDateUtils.toDateKey(date),
    )),
    // On auth error, we show absent state
    error: (err, _) => Stream.value(AttendanceModel.absent(
      studentId: 'error',
      date: MessDateUtils.toDateKey(date),
    )),
  );
});



final weekAttendanceProvider = FutureProvider<Map<String, AttendanceModel>>((
  ref,
) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return {};

  final repo = ref.watch(attendanceRepositoryProvider);
  final weekDays = ref.watch(currentWeekDaysProvider);

  return repo.getWeekAttendance(uid: user.uid, weekDays: weekDays);
});


class AttendanceNotifier extends StateNotifier<AsyncValue<void>> {
  final AttendanceRepository _repo;
  final String _uid;

  AttendanceNotifier(this._repo, this._uid)
    : super(const AsyncValue.data(null));

  Future<void> markMeal({
    required DateTime date,
    required bool? lunch,
    required bool? dinner,
    required AttendanceModel current,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repo.markAttendance(
        uid: _uid,
        date: date,
        lunch: lunch ?? current.lunch,
        dinner: dinner ?? current.dinner,
      );
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final attendanceNotifierProvider =
    StateNotifierProvider<AttendanceNotifier, AsyncValue<void>>((ref) {
      final user = ref.watch(authUserProvider).value;
      final repo = ref.watch(attendanceRepositoryProvider);
      return AttendanceNotifier(repo, user?.uid ?? '');
    });

