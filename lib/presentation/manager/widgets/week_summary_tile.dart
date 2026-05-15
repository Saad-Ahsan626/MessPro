import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/meal_count_model.dart';

class WeekSummaryTile extends StatelessWidget {
  final DayCountSummary summary;
  final bool isToday;
  final bool isPast;

  const WeekSummaryTile({
    super.key,
    required this.summary,
    required this.isToday,
    required this.isPast,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayAbbr = dayNames[summary.dateTime.weekday - 1];

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isToday
              ? AppColors.primary.withValues(alpha: 0.5)
              : isDark
              ? AppColors.darkBorder
              : AppColors.lightBorder,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          // Day badge
          Container(
            width: 48,
            height: 48,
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
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isToday
                        ? Colors.white
                        : isPast
                        ? (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary)
                        : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary),
                  ),
                ),
                Text(
                  '${summary.dateTime.day}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isToday
                        ? Colors.white
                        : isPast
                        ? (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary)
                        : (isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // Divider
          Container(
            width: 1,
            height: 40,
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),

          const SizedBox(width: 16),

          // Lunch count chip
          Expanded(
            child: _CountChip(
              label: 'Lunch',
              count: summary.lunchCount,
              color: AppColors.lunchColor,
              icon: Icons.wb_sunny_outlined,
              isDark: isDark,
            ),
          ),

          const SizedBox(width: 10),

          // Dinner count chip
          Expanded(
            child: _CountChip(
              label: 'Dinner',
              count: summary.dinnerCount,
              color: AppColors.dinnerColor,
              icon: Icons.nights_stay_outlined,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;
  final bool isDark;

  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: count > 0
            ? color.withValues(alpha: 0.1)
            : isDark
            ? AppColors.darkSurface
            : AppColors.lightBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: count > 0
              ? color.withValues(alpha: 0.3)
              : isDark
              ? AppColors.darkBorder
              : AppColors.lightBorder,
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
                  letterSpacing: 0.5,
                  color: count > 0
                      ? color
                      : isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              Text(
                count > 0 ? 'eating' : 'none',
                style: TextStyle(
                  fontSize: 10,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: count > 0
                  ? color
                  : isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
