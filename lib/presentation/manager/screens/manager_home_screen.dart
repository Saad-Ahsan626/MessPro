import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../data/models/meal_count_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/manager_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../widgets/manager_header.dart';
import '../widgets/count_card.dart';
import '../widgets/week_summary_tile.dart';
import 'student_list_screen.dart';
import '../../../core/theme/theme_provider.dart';
import 'menu_management_screen.dart';

class ManagerHomeScreen extends ConsumerWidget {
  const ManagerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Start auto-refresh timer
    ref.watch(autoRefreshProvider);

    final todayCount = ref.watch(todayMealCountProvider);
    final weekSummary = ref.watch(weekSummaryProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final today = DateTime.now();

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
          // Online/offline indicator
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(
              isOnline ? Icons.wifi : Icons.wifi_off,
              size: 18,
              color: isOnline ? Colors.white70 : Colors.red.shade200,
            ),
          ),
          IconButton(
            icon: Icon(
              ref.watch(themeProvider) == ThemeMode.dark
                  ? Icons.wb_sunny_outlined
                  : Icons.nights_stay_outlined,
            ),
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
          ),

          // Menu management
          IconButton(
            icon: const Icon(Icons.restaurant_menu_rounded),
            tooltip: 'Manage Menu',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MenuManagementScreen()),
            ),
          ),

          // Manual refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh now',
            onPressed: () {
              ref.invalidate(todayMealCountProvider);
              ref.invalidate(weekSummaryProvider);
            },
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
          const OfflineBanner(),
          const ManagerHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(todayMealCountProvider);
                ref.invalidate(weekSummaryProvider);
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: ListView(
                padding: const EdgeInsets.only(top: 20, bottom: 32),
                children: [
                  // ── TODAY'S COUNTS ──
                  _SectionLabel(label: "Today's Meal Counts"),
                  const SizedBox(height: 8),

                  todayCount.when(
                    loading: () => const _LoadingCards(),
                    error: (e, _) => _ErrorWidget(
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

                  // ── WEEK SUMMARY ──
                  _SectionLabel(label: 'This Week — Summary'),
                  const SizedBox(height: 8),

                  weekSummary.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (e, _) => _ErrorWidget(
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
                  const Center(
                    child: Text(
                      'Pull down to refresh · Auto-refreshes every 5s',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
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

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(height: 20),
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text(
          'Fetching meal counts...',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        SizedBox(height: 20),
      ],
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorWidget({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          const Text('Failed to load data'),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
