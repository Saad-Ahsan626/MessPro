import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/cutoff_utils.dart';

class MealCard extends StatelessWidget {
  final DateTime date;
  final MealType mealType;
  final bool isMarked;
  final bool isOpen;
  final bool isLoading;
  final VoidCallback? onToggle;

  const MealCard({
    super.key,
    required this.date,
    required this.mealType,
    required this.isMarked,
    required this.isOpen,
    required this.isLoading,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isLunch = mealType == MealType.lunch;
    final mealColor = isLunch ? AppColors.lunchColor : AppColors.dinnerColor;
    final mealLabel = isLunch ? 'Lunch' : 'Dinner';
    final mealTime = isLunch ? '11:30 AM – 1:00 PM' : '6:30 PM – 7:30 PM';
    final mealIcon = isLunch ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // Meal icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: mealColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(mealIcon, color: mealColor, size: 28),
            ),
            const SizedBox(width: 16),

            // Meal info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mealLabel,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    mealTime,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                  if (!isOpen) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.lock_outline,
                            size: 12, color: Theme.of(context).textTheme.bodyMedium?.color),
                        const SizedBox(width: 4),
                        Text(
                          CutoffUtils.cutoffLabel(date, mealType),
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Toggle or locked state
            if (isLoading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (!isOpen)
              // Past cutoff — show locked status chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isMarked
                      ? AppColors.presentColor.withValues(alpha: 0.1)
                      : AppColors.absentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isMarked ? 'Eating ✓' : 'Not Eating',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isMarked
                        ? AppColors.presentColor
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
              )
            else
              
              Transform.scale(
                scale: 1.1,
                child: Switch(
                  value: isMarked,
                  onChanged: (_) => onToggle?.call(),
                  activeThumbColor: AppColors.presentColor,
                  activeTrackColor: AppColors.presentColor.withValues(alpha: 0.3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}