import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/attendance_model.dart';
import '../data/repositories/attendance_repository.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/cutoff_utils.dart';
import 'auth_provider.dart';
import 'connectivity_provider.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(),
);

// Server time — uses cached offset (Group 1)
final serverTimeProvider = FutureProvider<DateTime>((ref) async {
  final isOnline = ref.watch(isOnlineProvider);
  if (!isOnline) return DateTime.now();
  return CutoffUtils.getServerTime();
});

// Current week days
final currentWeekDaysProvider = Provider<List<DateTime>>((ref) {
  return MessDateUtils.currentWeekDays(DateTime.now());
});

// ─────────────────────────────────────
// WEEKLY ATTENDANCE STREAM
// Single stream for entire week (1 listener)
// Much cheaper than 7 separate listeners
// ─────────────────────────────────────
final weeklyAttendanceStreamProvider = StreamProvider<WeeklyAttendanceModel>((
  ref,
) {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return const Stream.empty();

  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.weekAttendanceStream(uid: user.uid, anyDayInWeek: DateTime.now());
});

// ─────────────────────────────────────
// TODAY'S PENDING SYNC CHECK
// ─────────────────────────────────────
final todayPendingSyncProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return false;

  final repo = ref.watch(attendanceRepositoryProvider);
  final weekDocId = MessDateUtils.weeklyAttendanceDocId(
    user.uid,
    DateTime.now(),
  );
  return repo.isPendingSync(weekDocId);
});

// ─────────────────────────────────────
// ATTENDANCE NOTIFIER
// Smart invalidation — only invalidates
// when data actually changes
// ─────────────────────────────────────
class AttendanceNotifier extends StateNotifier<AsyncValue<void>> {
  final AttendanceRepository _repo;
  final String _uid;
  final Ref _ref;

  AttendanceNotifier(this._repo, this._uid, this._ref)
    : super(const AsyncValue.data(null));

  Future<void> markMeal({
    required DateTime date,
    required bool lunch,
    required bool dinner,
  }) async {
    state = const AsyncValue.loading();
    try {
      final isOnline = _ref.read(isOnlineProvider);

      await _repo.markAttendance(
        uid: _uid,
        date: date,
        lunch: lunch,
        dinner: dinner,
        isOnline: isOnline,
      );

      // Smart invalidation — only refresh pending sync
      // weeklyAttendanceStreamProvider auto-updates via stream
      // No need to invalidate it manually
      _ref.invalidate(todayPendingSyncProvider);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> onSyncComplete() async {
    await _repo.clearAllPendingSync();
    _ref.invalidate(todayPendingSyncProvider);
    // Stream auto-refreshes — no manual invalidation needed
  }
}

final attendanceNotifierProvider =
    StateNotifierProvider<AttendanceNotifier, AsyncValue<void>>((ref) {
      final user = ref.watch(authRepositoryProvider).currentUser;
      final repo = ref.watch(attendanceRepositoryProvider);
      return AttendanceNotifier(repo, user?.uid ?? '', ref);
    });
