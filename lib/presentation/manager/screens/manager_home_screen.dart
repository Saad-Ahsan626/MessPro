import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../data/models/meal_count_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/manager_provider.dart';
import '../widgets/count_card.dart';
import '../widgets/manager_header.dart';
import '../widgets/week_summary_tile.dart';
import 'student_list_screen.dart';
import 'menu_management_screen.dart';

class ManagerHomeScreen extends ConsumerWidget {
  const ManagerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Start auto-refresh

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayCount = ref.watch(todayMealCountProvider);
    final weekSummary = ref.watch(weekSummaryProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final themeMode = ref.watch(themeProvider);
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      body: Column(
        children: [
          const OfflineBanner(),

          // Custom AppBar
          _buildAppBar(context, ref, isDark, isOnline, themeMode),

          // Body
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(todayMealCountProvider);
                ref.invalidate(weekSummaryProvider);
                ref.read(lastRefreshTimeProvider.notifier).state =
                    DateTime.now();
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  // Header card
                  const ManagerHeader(),

                  const SizedBox(height: 20),

                  // Section label — Today
                  _SectionLabel(label: "TODAY'S COUNTS", isDark: isDark),

                  const SizedBox(height: 12),

                  // Count cards
                  todayCount.when(
                    loading: () => const _LoadingState(),
                    error: (e, _) => _ErrorState(
                      onRetry: () => ref.invalidate(todayMealCountProvider),
                    ),
                    data: (counts) => Column(
                      children: [
                        CountCard(
                          mealType: MealType.lunch,
                          count: counts.lunchCount,
                          students: counts.lunchStudents,
                          onViewList: () => _openStudentList(
                            context,
                            mealType: MealType.lunch,
                            students: counts.lunchStudents,
                            date: counts.date,
                          ),
                        ),
                        CountCard(
                          mealType: MealType.dinner,
                          count: counts.dinnerCount,
                          students: counts.dinnerStudents,
                          onViewList: () => _openStudentList(
                            context,
                            mealType: MealType.dinner,
                            students: counts.dinnerStudents,
                            date: counts.date,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Section label — Week
                  _SectionLabel(label: 'THIS WEEK — SUMMARY', isDark: isDark),

                  const SizedBox(height: 12),

                  // Week summary
                  weekSummary.when(
                    loading: () => const _LoadingState(),
                    error: (e, _) => _ErrorState(
                      onRetry: () => ref.invalidate(weekSummaryProvider),
                    ),
                    data: (summaries) => Column(
                      children: summaries.map((summary) {
                        final isToday = MessDateUtils.isSameDay(
                          summary.dateTime,
                          today,
                        );
                        final isPast = MessDateUtils.isPastDay(
                          summary.dateTime,
                          today,
                        );
                        return WeekSummaryTile(
                          summary: summary,
                          isToday: isToday,
                          isPast: isPast,
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Pull to refresh hint
                  Center(
                    child: Text(
                      'Pull down to refresh · Auto-refreshes every 5s',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    bool isOnline,
    ThemeMode themeMode,
  ) {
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
              color: AppColors.primary.withOpacity(0.15),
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
              themeMode == ThemeMode.dark
                  ? Icons.wb_sunny_outlined
                  : Icons.nights_stay_outlined,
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

          const SizedBox(width: 4),

          // Menu management button
          IconButton(
            icon: Icon(
              Icons.restaurant_menu_rounded,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              size: 22,
            ),
            tooltip: 'Manage Menu',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MenuManagementScreen()),
            ),
          ),

          // Cache refresh button
          IconButton(
            icon: Icon(
              Icons.people_outline_rounded,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              size: 22,
            ),
            tooltip: 'Refresh student names cache',
            onPressed: () async {
              await ref.read(nameCacheNotifierProvider.notifier).refreshCache();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Student names cache refreshed'),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              }
            },
          ),

          // Data refresh button
          IconButton(
            icon: Icon(
              Icons.refresh_rounded,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              size: 22,
            ),
            onPressed: () {
              ref.invalidate(todayMealCountProvider);
              ref.invalidate(weekSummaryProvider);
              ref.read(lastRefreshTimeProvider.notifier).state = DateTime.now();
            },
          ),

          // Avatar / logout
          GestureDetector(
            onTap: () => ref.read(loginProvider.notifier).signOut(),
            child: const CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary,
              child: Text(
                'M',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openStudentList(
    BuildContext context, {
    required MealType mealType,
    required List<StudentMealInfo> students,
    required String date,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentListScreen(
          mealType: mealType,
          students: students,
          date: date,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────
// HELPER WIDGETS
// ─────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isDark;

  const _SectionLabel({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 40,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
          const SizedBox(height: 8),
          Text(
            'Failed to load data',
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
