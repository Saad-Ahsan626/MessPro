import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/attendance_model.dart';
import '../data/repositories/attendance_repository.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/cutoff_utils.dart';
import 'auth_provider.dart';
import 'connectivity_provider.dart';

// Repository provider
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository();
});

// Server time provider — with offline fallback
final serverTimeProvider = FutureProvider<DateTime>((ref) async {
  final isOnline = ref.watch(isOnlineProvider);

  // If offline, return device time as fallback
  // Not ideal but acceptable — cutoff logic still works for UI
  if (!isOnline) return DateTime.now();

  return CutoffUtils.getServerTime();
});

// Today's date key
final todayKeyProvider = Provider<String>((ref) {
  return MessDateUtils.toDateKey(DateTime.now());
});

// Current week days provider
final currentWeekDaysProvider = Provider<List<DateTime>>((ref) {
  return MessDateUtils.currentWeekDays(DateTime.now());
});

// Today's attendance — real-time stream (works offline via Firestore cache)
final todayAttendanceProvider = StreamProvider<AttendanceModel>((ref) {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return const Stream.empty();

  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.attendanceStream(uid: user.uid, date: DateTime.now());
});

// Week attendance provider
final weekAttendanceProvider = FutureProvider<Map<String, AttendanceModel>>((
  ref,
) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return {};

  final repo = ref.watch(attendanceRepositoryProvider);
  final weekDays = ref.watch(currentWeekDaysProvider);

  return repo.getWeekAttendance(uid: user.uid, weekDays: weekDays);
});

// Pending sync provider — checks if today's doc is pending sync
final todayPendingSyncProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return false;

  final repo = ref.watch(attendanceRepositoryProvider);
  final docId = MessDateUtils.attendanceDocId(user.uid, DateTime.now());
  return repo.isPendingSync(docId);
});

// Attendance marking notifier
class AttendanceNotifier extends StateNotifier<AsyncValue<void>> {
  final AttendanceRepository _repo;
  final String _uid;
  final Ref _ref;

  AttendanceNotifier(this._repo, this._uid, this._ref)
    : super(const AsyncValue.data(null));

  Future<void> markMeal({
    required DateTime date,
    required bool? lunch,
    required bool? dinner,
    required AttendanceModel current,
  }) async {
    state = const AsyncValue.loading();
    try {
      final isOnline = _ref.read(isOnlineProvider);

      await _repo.markAttendance(
        uid: _uid,
        date: date,
        lunch: lunch ?? current.lunch,
        dinner: dinner ?? current.dinner,
        isOnline: isOnline,
      );

      // Refresh pending sync status
      _ref.invalidate(todayPendingSyncProvider);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Called when connectivity is restored
  /// Clears all pending sync flags
  Future<void> onSyncComplete() async {
    await _repo.clearAllPendingSync();
    _ref.invalidate(todayPendingSyncProvider);
    _ref.invalidate(weekAttendanceProvider);
  }
}

final attendanceNotifierProvider =
    StateNotifierProvider<AttendanceNotifier, AsyncValue<void>>((ref) {
      final user = ref.watch(authRepositoryProvider).currentUser;
      final repo = ref.watch(attendanceRepositoryProvider);
      return AttendanceNotifier(repo, user?.uid ?? '', ref);
    });
