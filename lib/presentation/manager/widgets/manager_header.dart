import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../providers/manager_provider.dart';

class ManagerHeader extends ConsumerWidget {
  const ManagerHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastRefresh = ref.watch(lastRefreshTimeProvider);
    final tick = ref.watch(autoRefreshProvider);
    final today = DateTime.now();

    // Format last refresh time
    final h = lastRefresh.hour.toString().padLeft(2, '0');
    final m = lastRefresh.minute.toString().padLeft(2, '0');
    final s = lastRefresh.second.toString().padLeft(2, '0');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(color: AppColors.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mess Manager Dashboard',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            MessDateUtils.fullDateLabel(today),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Refresh indicator
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: Colors.white54,
                  value: null,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Auto-refreshing every 5s · Last: $h:$m:$s',
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
