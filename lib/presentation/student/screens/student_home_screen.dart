import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/sync_badge.dart';
import '../../../data/models/attendance_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../widgets/today_header.dart';
import '../widgets/meal_card.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../providers/notification_provider.dart';

class StudentHomeScreen extends ConsumerStatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  ConsumerState<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends ConsumerState<StudentHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _setupConnectivityListener();

      // Request notification permission + schedule reminder
      await ref.read(notificationNotifierProvider.notifier).setupForStudent();

      // Handle notification tap when app was terminated
      final payload =
          await LocalNotificationService.getInitialNotificationPayload();
      if (payload == NotificationPayloads.weeklyScreen && mounted) {
        context.push('/student/weekly');
      }
    });
  }

  void _setupConnectivityListener() {
    ref.listenManual(isOnlineProvider, (previous, current) async {
      // Transition: offline → online
      if (previous == false && current == true) {
        // Give Firestore a moment to sync
        await Future.delayed(const Duration(seconds: 2));

        if (!mounted) return;

        // Clear pending sync flags
        await ref.read(attendanceNotifierProvider.notifier).onSyncComplete();

        if (!mounted) return;

        // Show sync complete snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.cloud_done, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Text('Back online — all changes synced successfully'),
              ],
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final todayAttendance = ref.watch(todayAttendanceProvider);
    final serverTime = ref.watch(serverTimeProvider);
    final markingState = ref.watch(attendanceNotifierProvider);
    final pendingSync = ref.watch(todayPendingSyncProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final currentDate = ref.watch(currentDateProvider);
    final isMarking = markingState is AsyncLoading;
    final isPending = pendingSync.asData?.value ?? false;

    // Listen for marking errors
    ref.listen<AsyncValue<void>>(attendanceNotifierProvider, (_, next) {
      if (next is AsyncError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: ${next.error}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'MessPro',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          // Connectivity icon in AppBar
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(
              isOnline ? Icons.wifi : Icons.wifi_off,
              size: 18,
              color: isOnline ? Colors.white70 : Colors.red.shade200,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Weekly View',
            onPressed: () => context.push('/student/weekly'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async => ref.read(loginProvider.notifier).signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Offline banner — shows only when offline
          const OfflineBanner(),

          TodayHeader(date: currentDate),

          Expanded(
            child: todayAttendance.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    'Error: $e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ),
              data: (attendance) {
                // Determine if marking is open (default to open if server time is loading)
                final now = serverTime.value ?? currentDate;
                final lunchOpen = CutoffUtils.isMarkingOpen(
                  serverTime: now,
                  date: currentDate,
                  meal: MealType.lunch,
                );
                final dinnerOpen = CutoffUtils.isMarkingOpen(
                  serverTime: now,
                  date: currentDate,
                  meal: MealType.dinner,
                );

                return _buildContent(
                  context: context,
                  ref: ref,
                  attendance: attendance,
                  currentDate: currentDate,
                  lunchOpen: lunchOpen,
                  dinnerOpen: dinnerOpen,
                  isMarking: isMarking,
                  isPending: isPending,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required WidgetRef ref,
    required AttendanceModel attendance,
    required DateTime currentDate,
    required bool lunchOpen,
    required bool dinnerOpen,
    required bool isMarking,
    required bool isPending,
  }) {
    return ListView(
      padding: const EdgeInsets.only(top: 20, bottom: 32),
      children: [
        const Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Mark your meals for today',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Lunch card with sync badge
        SyncBadge(
          isPending: isPending,
          child: MealCard(
            mealType: MealType.lunch,
            isMarked: attendance.lunch,
            isOpen: lunchOpen,
            isLoading: isMarking,
            onToggle: lunchOpen
                ? () => ref
                      .read(attendanceNotifierProvider.notifier)
                      .markMeal(
                        date: currentDate,
                        lunch: !attendance.lunch,
                        dinner: null,
                        current: attendance,
                      )
                : null,
          ),
        ),

        // Dinner card with sync badge
        SyncBadge(
          isPending: isPending,
          child: MealCard(
            mealType: MealType.dinner,
            isMarked: attendance.dinner,
            isOpen: dinnerOpen,
            isLoading: isMarking,
            onToggle: dinnerOpen
                ? () => ref
                      .read(attendanceNotifierProvider.notifier)
                      .markMeal(
                        date: currentDate,
                        lunch: null,
                        dinner: !attendance.dinner,
                        current: attendance,
                      )
                : null,
          ),
        ),

        const SizedBox(height: 24),

        // Weekly view button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: OutlinedButton.icon(
            onPressed: () => context.push('/student/weekly'),
            icon: const Icon(Icons.calendar_month_outlined),
            label: const Text('View & Mark Full Week'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // ── TEMPORARY TEST BUTTON — Remove before production ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: OutlinedButton.icon(
            onPressed: () async {
              await LocalNotificationService.showTestNotification();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Test notification sent — check your notification bar',
                    ),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('[Test] Send Notification Now'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: const BorderSide(color: Colors.orange),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        // Info note
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: Colors.amber.shade700,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Default is absent. You must actively mark to be counted. '
                    'Lunch closes at 10:00 AM, Dinner closes at 5:00 PM.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.amber.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
