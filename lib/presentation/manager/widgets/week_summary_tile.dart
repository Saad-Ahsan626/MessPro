import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_utils.dart';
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isToday ? AppColors.primary.withOpacity(0.06) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isToday
            ? Border.all(color: AppColors.primary, width: 1.5)
            : Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          // Day label
          SizedBox(
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MessDateUtils.dayLabel(summary.dateTime).split(' ')[0],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isToday
                        ? AppColors.primary
                        : isPast
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  MessDateUtils.dayLabel(summary.dateTime).split(' ')[1],
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isToday
                        ? AppColors.primary
                        : isPast
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
                if (isToday)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Today',
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 16),
          const VerticalDivider(width: 1, thickness: 1),
          const SizedBox(width: 16),

          // Lunch count
          Expanded(
            child: _CountChip(
              label: 'Lunch',
              count: summary.lunchCount,
              color: AppColors.lunchColor,
              icon: Icons.wb_sunny_outlined,
            ),
          ),

          const SizedBox(width: 10),

          // Dinner count
          Expanded(
            child: _CountChip(
              label: 'Dinner',
              count: summary.dinnerCount,
              color: AppColors.dinnerColor,
              icon: Icons.nights_stay_outlined,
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

  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: count > 0 ? color.withOpacity(0.08) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: count > 0 ? color.withOpacity(0.3) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 14, color: count > 0 ? color : Colors.grey),
          const SizedBox(height: 3),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: count > 0 ? color : Colors.grey,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: count > 0 ? color.withOpacity(0.8) : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
