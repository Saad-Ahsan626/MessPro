import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/local_notification_service.dart';

// Tracks whether notification permission has been granted
final notificationPermissionProvider =
    StateProvider<bool>((ref) => false);

// Handles permission request + scheduling in one call
class NotificationNotifier extends StateNotifier<AsyncValue<void>> {
  NotificationNotifier() : super(const AsyncValue.data(null));

  /// Call this after student logs in
  /// Requests permission and schedules weekly reminder
  Future<void> setupForStudent() async {
    state = const AsyncValue.loading();
    try {
      final granted =
          await LocalNotificationService.requestPermissions();

      if (granted) {
        await LocalNotificationService.scheduleWeeklyReminder();
      }

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Call this on logout
  Future<void> cancelReminders() async {
    await LocalNotificationService.cancelWeeklyReminder();
    state = const AsyncValue.data(null);
  }
}

final notificationNotifierProvider =
    StateNotifierProvider<NotificationNotifier, AsyncValue<void>>(
  (ref) => NotificationNotifier(),
);