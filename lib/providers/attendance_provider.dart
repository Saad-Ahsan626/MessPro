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

final todayKeyProvider = Provider<String>((ref) {
  return MessDateUtils.toDateKey(DateTime.now());
});

final currentWeekDaysProvider = Provider<List<DateTime>>((ref) {
  return MessDateUtils.currentWeekDays(DateTime.now());
});

final todayAttendanceProvider = StreamProvider<AttendanceModel>((ref) {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return const Stream.empty();

  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.attendanceStream(uid: user.uid, date: DateTime.now());
});

final weekAttendanceProvider = FutureProvider<Map<String, AttendanceModel>>((
  ref,
) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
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
      final user = ref.watch(authRepositoryProvider).currentUser;
      final repo = ref.watch(attendanceRepositoryProvider);
      return AttendanceNotifier(repo, user?.uid ?? '');
    });
