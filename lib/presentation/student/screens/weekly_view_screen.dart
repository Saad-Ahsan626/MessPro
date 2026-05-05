import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../data/models/attendance_model.dart';
import '../../../providers/attendance_provider.dart';
import '../widgets/weekly_day_tile.dart';

class WeeklyViewScreen extends ConsumerWidget {
  const WeeklyViewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekDays = ref.watch(currentWeekDaysProvider);
    final weekAttendance = ref.watch(weekAttendanceProvider);
    final serverTime = ref.watch(serverTimeProvider);
    final markingState = ref.watch(attendanceNotifierProvider);
    final isMarking = markingState is AsyncLoading;
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'This Week',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: serverTime.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('Could not fetch server time'),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(serverTimeProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (now) => weekAttendance.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              const Center(child: Text('Failed to load weekly data')),
          data: (attendanceMap) => ListView(
            padding: const EdgeInsets.only(top: 16, bottom: 32),
            children: [
              // Week range header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${MessDateUtils.dayLabel(weekDays.first)} – '
                      '${MessDateUtils.dayLabel(weekDays.last)}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),

              const Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _LegendItem(color: AppColors.lunchColor, label: 'Lunch'),
                    const SizedBox(width: 16),
                    _LegendItem(color: AppColors.dinnerColor, label: 'Dinner'),
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.lock_outline,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Locked',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              ...weekDays.map((date) {
                final dateKey = MessDateUtils.toDateKey(date);
                final attendance = attendanceMap[dateKey];
                final isToday = MessDateUtils.isSameDay(date, today);

                return WeeklyDayTile(
                  date: date,
                  attendance: attendance,
                  serverTime: now,
                  isToday: isToday,
                  isLoading: isMarking,
                  onChanged: (lunch, dinner) {
                    ref
                        .read(attendanceNotifierProvider.notifier)
                        .markMeal(
                          date: date,
                          lunch: lunch,
                          dinner: dinner,
                          current:
                              attendance ??
                              AttendanceModel.absent(
                                studentId: '',
                                date: dateKey,
                              ),
                        );
                    // Refresh week data after marking
                    ref.invalidate(weekAttendanceProvider);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
