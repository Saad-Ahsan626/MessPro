import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../data/models/attendance_model.dart';

class WeeklyDayTile extends StatelessWidget {
  final DateTime date;
  final AttendanceModel? attendance;
  final DateTime serverTime;
  final bool isToday;
  final bool isLoading;
  final void Function(bool lunch, bool dinner) onChanged;

  const WeeklyDayTile({
    super.key,
    required this.date,
    required this.attendance,
    required this.serverTime,
    required this.isToday,
    required this.isLoading,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isPast = MessDateUtils.isPastDay(date, serverTime);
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

    final lunchMarked = attendance?.lunch ?? false;
    final dinnerMarked = attendance?.dinner ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: isToday
            ? AppColors.primary.withValues(alpha: 0.05)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: isToday
            ? Border.all(color: AppColors.primary, width: 1.5)
            : Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Day label
            SizedBox(
              width: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MessDateUtils.dayLabel(date).split(' ')[0],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isToday
                          ? AppColors.primary
                          : isPast
                              ? Theme.of(context).textTheme.bodyMedium?.color
                              : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  Text(
                    MessDateUtils.dayLabel(date).split(' ')[1],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isToday
                          ? AppColors.primary
                          : isPast
                              ? Theme.of(context).textTheme.bodyMedium?.color
                              : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  if (isToday)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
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

            const SizedBox(width: 12),
            const VerticalDivider(width: 1),
            const SizedBox(width: 12),

            // Lunch toggle
            Expanded(
              child: _MealToggleCell(
                label: 'Lunch',
                icon: Icons.wb_sunny_outlined,
                color: AppColors.lunchColor,
                isMarked: lunchMarked,
                isOpen: lunchOpen,
                isLoading: isLoading,
                onToggle: lunchOpen
                    ? () => onChanged(!lunchMarked, dinnerMarked)
                    : null,
              ),
            ),

            const SizedBox(width: 8),

            // Dinner toggle
            Expanded(
              child: _MealToggleCell(
                label: 'Dinner',
                icon: Icons.nights_stay_outlined,
                color: AppColors.dinnerColor,
                isMarked: dinnerMarked,
                isOpen: dinnerOpen,
                isLoading: isLoading,
                onToggle: dinnerOpen
                    ? () => onChanged(lunchMarked, !dinnerMarked)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealToggleCell extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isMarked;
  final bool isOpen;
  final bool isLoading;
  final VoidCallback? onToggle;

  const _MealToggleCell({
    required this.label,
    required this.icon,
    required this.color,
    required this.isMarked,
    required this.isOpen,
    required this.isLoading,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isOpen && !isLoading ? onToggle : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: !isOpen
              ? Theme.of(context).dividerColor.withValues(alpha: 0.1)
              : isMarked
                  ? color.withValues(alpha: 0.1)
                  : Theme.of(context).dividerColor.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: !isOpen
                ? Theme.of(context).dividerColor.withValues(alpha: 0.2)
                : isMarked
                    ? color.withValues(alpha: 0.4)
                    : Theme.of(context).dividerColor.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isOpen ? icon : Icons.lock_outline,
              size: 16,
              color: !isOpen
                  ? Colors.grey
                  : isMarked
                      ? color
                      : Colors.grey,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: !isOpen
                    ? Colors.grey
                    : isMarked
                        ? color
                        : Colors.grey,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isOpen
                  ? (isMarked ? 'Yes' : 'No')
                  : (isMarked ? '✓' : '–'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: !isOpen
                    ? Colors.grey.shade500
                    : isMarked
                        ? color
                        : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}