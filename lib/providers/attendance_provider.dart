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


// ─────────────────────────────────────
// WEEKLY ATTENDANCE STREAM
// Single stream for entire week (1 listener)
// Much cheaper than 7 separate listeners
// Watches authUserProvider so it rebuilds
// when the logged-in user changes.
// ─────────────────────────────────────
final weeklyAttendanceStreamProvider = StreamProvider<WeeklyAttendanceModel>((
  ref,
) {
  // Watch the Firebase auth user stream — rebuilds when user changes
  final firebaseUser = ref.watch(authUserProvider).asData?.value;
  if (firebaseUser == null) return const Stream.empty();

  // Watch server time so this stream is recreated when the week changes
  // (e.g., app kept open past midnight into a new week)
  final serverTime = ref.watch(serverTimeProvider);
  final now = serverTime.asData?.value ?? DateTime.now();

  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.weekAttendanceStream(uid: firebaseUser.uid, anyDayInWeek: now);
});

// ─────────────────────────────────────
// TODAY'S PENDING SYNC CHECK
// ─────────────────────────────────────
final todayPendingSyncProvider = FutureProvider<bool>((ref) async {
  // Watch auth stream reactively
  final firebaseUser = ref.watch(authUserProvider).asData?.value;
  if (firebaseUser == null) return false;

  // Use server time so "today" stays correct if app crosses midnight
  final serverTime = ref.watch(serverTimeProvider);
  final now = serverTime.asData?.value ?? DateTime.now();

  final repo = ref.watch(attendanceRepositoryProvider);
  final weekDocId = MessDateUtils.weeklyAttendanceDocId(firebaseUser.uid, now);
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
    // Guard: bail out if the UID is empty (provider was created before auth
    // had emitted a value). Writing with an empty UID would create a
    // corrupted Firestore document: attendance/_W<week>_<year>.
    if (_uid.isEmpty) {
      state = AsyncValue.error(
        Exception('Cannot mark meal: user is not authenticated yet.'),
        StackTrace.current,
      );
      return;
    }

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
      // Watch auth stream reactively — rebuilds when user changes
      final firebaseUser = ref.watch(authUserProvider).asData?.value;
      final repo = ref.watch(attendanceRepositoryProvider);
      return AttendanceNotifier(repo, firebaseUser?.uid ?? '', ref);
    });
