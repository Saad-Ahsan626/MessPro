import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../data/models/attendance_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/menu_provider.dart';
import '../../../providers/notification_provider.dart';
import '../widgets/menu_item_chip.dart';

class StudentHomeScreen extends ConsumerStatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  ConsumerState<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends ConsumerState<StudentHomeScreen> {
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _setupConnectivityListener();
      await ref.read(notificationNotifierProvider.notifier).setupForStudent();
      final payload =
          await LocalNotificationService.getInitialNotificationPayload();
      if (payload == NotificationPayloads.weeklyScreen && mounted) {
        // Home screen already shows the full weekly view — no navigation needed
        // (student is already on /student when this fires)
      }
    });
  }

  void _setupConnectivityListener() {
    ref.listenManual(isOnlineProvider, (previous, current) async {
      if (previous == false && current == true) {
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        await ref.read(attendanceNotifierProvider.notifier).onSyncComplete();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.cloud_done, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Text('Back online — all changes synced'),
              ],
            ),
            backgroundColor: AppColors.success,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userAsync = ref.watch(currentUserProvider);
    final isOnline = ref.watch(isOnlineProvider);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      body: Column(
        children: [
          const OfflineBanner(),
          _buildAppBar(context, ref, isDark, isOnline, userAsync),
          Expanded(
            child: _currentTab == 0 ? _MealSelectionTab() : _MealHistoryTab(),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(isDark),
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    bool isOnline,
    AsyncValue userAsync,
  ) {
    final themeMode = ref.watch(themeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;

    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 20,
        right: 20,
        bottom: 12,
      ),
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      child: Row(
        children: [
          // Logo
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),

          // App name
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'MessPro',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const TextSpan(
                  text: '.',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Theme toggle
          IconButton(
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
            icon: Icon(
              isDarkMode ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              size: 22,
            ),
          ),

          // Connectivity
          Icon(
            isOnline ? Icons.wifi : Icons.wifi_off,
            size: 18,
            color: isOnline ? AppColors.darkTextSecondary : AppColors.error,
          ),

          const SizedBox(width: 8),

          // Avatar / logout
          GestureDetector(
            onTap: () => ref.read(loginProvider.notifier).signOut(),
            child: userAsync.when(
              data: (user) => CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Text(
                  user?.name.isNotEmpty == true
                      ? user!.name[0].toUpperCase()
                      : 'S',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              loading: () => const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Text(
                  'S',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              error: (_, __) => const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Text(
                  'S',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentTab,
        onTap: (i) => setState(() => _currentTab = i),
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_menu_rounded),
            label: 'Meal Selec...',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'Meal Histo...',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────
// MEAL SELECTION TAB
// ─────────────────────────────────────
class _MealSelectionTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userAsync = ref.watch(currentUserProvider);
    final serverTime = ref.watch(serverTimeProvider);
    final weeklyAttendance = ref.watch(weeklyAttendanceStreamProvider);
    final weekMenu = ref.watch(weekMenuStreamProvider);
    final markingState = ref.watch(attendanceNotifierProvider);
    final pendingSync = ref.watch(todayPendingSyncProvider);
    final isMarking = markingState is AsyncLoading;
    final isPending = pendingSync.asData?.value ?? false;
    final today = DateTime.now();
    final weekDays = MessDateUtils.currentWeekDays(today);

    return serverTime.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('Could not fetch server time'),
            ElevatedButton(
              onPressed: () => ref.invalidate(serverTimeProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (now) => weeklyAttendance.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('Failed to load attendance')),
        data: (weekModel) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Greeting card
            userAsync.when(
              data: (user) => _GreetingCard(
                name: user?.name ?? 'Student',
                isDark: isDark,
                today: today,
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            const SizedBox(height: 20),

            // Week days
            ...weekDays.map((date) {
              final dateKey = MessDateUtils.toDateKey(date);
              final isToday = MessDateUtils.isSameDay(date, today);
              final dayAttendance = weekModel.getDay(date);
              final menuItems = weekMenu.asData?.value[dateKey] ?? [];

              return _DayCard(
                date: date,
                isToday: isToday,
                lunchMarked: dayAttendance.lunch,
                dinnerMarked: dayAttendance.dinner,
                menuItems: menuItems,
                serverTime: now,
                isMarking: isMarking,
                isPending: isPending && isToday,
                isDark: isDark,
                onMark: (lunch, dinner) {
                  ref
                      .read(attendanceNotifierProvider.notifier)
                      .markMeal(
                        date: date,
                        lunch: lunch ?? dayAttendance.lunch,
                        dinner: dinner ?? dayAttendance.dinner,
                      );
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _GreetingCard extends StatelessWidget {
  final String name;
  final bool isDark;
  final DateTime today;

  const _GreetingCard({
    required this.name,
    required this.isDark,
    required this.today,
  });

  String get _greeting {
    final hour = today.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.grid_view_rounded, size: 14, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                'STUDENT PORTAL',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$_greeting, ',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                TextSpan(
                  text: name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Plan your upcoming meals for the week and\ntrack your dining history all in one place.',
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TODAY IS',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                    Text(
                      MessDateUtils.fullDateLabel(today),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final DateTime date;
  final bool isToday;
  final bool lunchMarked;
  final bool dinnerMarked;
  final List menuItems;
  final DateTime serverTime;
  final bool isMarking;
  final bool isPending;
  final bool isDark;
  final void Function(bool? lunch, bool? dinner) onMark;

  const _DayCard({
    required this.date,
    required this.isToday,
    required this.lunchMarked,
    required this.dinnerMarked,
    required this.menuItems,
    required this.serverTime,
    required this.isMarking,
    required this.isPending,
    required this.isDark,
    required this.onMark,
  });

  @override
  Widget build(BuildContext context) {
    // final isPast = MessDateUtils.isPastDay(date, serverTime);
    final lunchOpen = CutoffUtils.isMarkingOpen(
      serverTime: serverTime,
      date: date,
      meal: MealType.lunch,
    );
    final dinnerOpen = CutoffUtils.isMarkingOpen(
      serverTime: serverTime,
      date: date,
      meal: MealType.dinner,
    );

    // Day abbreviation
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayAbbr = dayNames[date.weekday - 1];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday
              ? AppColors.primary.withValues(alpha: 0.5)
              : isDark
              ? AppColors.darkBorder
              : AppColors.lightBorder,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          // Day header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Day badge
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isToday
                        ? AppColors.primary
                        : isDark
                        ? AppColors.darkSurface
                        : AppColors.lightBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayAbbr,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isToday
                              ? Colors.white
                              : isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isToday
                              ? Colors.white
                              : isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      MessDateUtils.dayLabel(date).split(' ')[0] == dayAbbr
                          ? _fullDayName(date.weekday)
                          : _fullDayName(date.weekday),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    Text(
                      MessDateUtils.toDateKey(date),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // Pending badge
                if (isPending)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sync, size: 10, color: Colors.orange),
                        SizedBox(width: 4),
                        Text(
                          'Pending',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.orange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Menu items
          if (menuItems.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: menuItems
                    .map((item) => MenuItemChip(item: item))
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Meal toggles row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                // Lunch toggle
                Expanded(
                  child: _MealToggle(
                    label: 'LUNCH',
                    isMarked: lunchMarked,
                    isOpen: lunchOpen,
                    color: AppColors.lunchColor,
                    isDark: isDark,
                    onTap: lunchOpen ? () => onMark(!lunchMarked, null) : null,
                  ),
                ),
                const SizedBox(width: 10),
                // Dinner toggle
                Expanded(
                  child: _MealToggle(
                    label: 'DINNER',
                    isMarked: dinnerMarked,
                    isOpen: dinnerOpen,
                    color: AppColors.dinnerColor,
                    isDark: isDark,
                    onTap: dinnerOpen
                        ? () => onMark(null, !dinnerMarked)
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fullDayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[weekday - 1];
  }
}

class _MealToggle extends StatelessWidget {
  final String label;
  final bool isMarked;
  final bool isOpen;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;

  const _MealToggle({
    required this.label,
    required this.isMarked,
    required this.isOpen,
    required this.color,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: !isOpen
              ? (isDark ? AppColors.darkSurface : AppColors.lightBackground)
              : isMarked
              ? color.withValues(alpha: 0.15)
              : (isDark ? AppColors.darkSurface : AppColors.lightBackground),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: !isOpen
                ? (isDark ? AppColors.darkBorder : AppColors.lightBorder)
                : isMarked
                ? color.withValues(alpha: 0.4)
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: !isOpen
                        ? (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary)
                        : isMarked
                        ? color
                        : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  !isOpen
                      ? 'Locked'
                      : isMarked
                      ? 'Confirmed'
                      : 'Tap to mark',
                  style: TextStyle(
                    fontSize: 11,
                    color: !isOpen
                        ? (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary)
                        : isMarked
                        ? color
                        : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary),
                  ),
                ),
              ],
            ),
            Icon(
              !isOpen
                  ? Icons.lock_outline_rounded
                  : isMarked
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: !isOpen
                  ? (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary)
                  : isMarked
                  ? color
                  : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────
// MEAL HISTORY TAB (placeholder)
// ─────────────────────────────────────
class _MealHistoryTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history_rounded,
            size: 64,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            'Meal History',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Coming in a future update',
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
