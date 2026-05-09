import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/cutoff_utils.dart';
import '../../../data/models/meal_count_model.dart';

class CountCard extends StatelessWidget {
  final MealType mealType;
  final int count;
  final List<StudentMealInfo> students;
  final VoidCallback onViewList;

  const CountCard({
    super.key,
    required this.mealType,
    required this.count,
    required this.students,
    required this.onViewList,
  });

  @override
  Widget build(BuildContext context) {
    final isLunch = mealType == MealType.lunch;
    final mealColor = isLunch ? AppColors.lunchColor : AppColors.dinnerColor;
    final mealLabel = isLunch ? 'Lunch' : 'Dinner';
    final mealTime = isLunch ? '11:30 AM – 1:00 PM' : '6:30 PM – 7:30 PM';
    final mealIcon =
        isLunch ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Meal label row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: mealColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(mealIcon, color: mealColor, size: 24),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mealLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      mealTime,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const Spacer(),

                // Big count number
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: mealColor,
                        height: 1,
                      ),
                    ),
                    Text(
                      'students',
                      style: TextStyle(
                        fontSize: 11,
                        color: mealColor.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Preview of first 3 student names
            if (students.isEmpty)
              Text(
                'No students marked for $mealLabel yet',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              )
            else ...[
              Text(
                'Students eating $mealLabel:',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),

              // Show first 3 names as preview
              ...students.take(3).map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: mealColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${s.rollNumber})',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

              // "View all" button
              if (students.length > 3) ...[
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onViewList,
                  child: Text(
                    'View all ${students.length} students →',
                    style: TextStyle(
                      fontSize: 13,
                      color: mealColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onViewList,
                  child: Text(
                    'View full list →',
                    style: TextStyle(
                      fontSize: 13,
                      color: mealColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}