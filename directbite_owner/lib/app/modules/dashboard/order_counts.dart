import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../widgets/app_card.dart';
import '../../widgets/motion.dart';

/// How many orders are at each point today. Opens the Orders tab.
class OrderCounts extends StatelessWidget {
  const OrderCounts({
    super.key,
    required this.waiting,
    required this.active,
    required this.delivered,
    required this.onTap,
  });

  final int waiting;
  final int active;

  /// Today only.
  final int delivered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(vertical: 14),
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          children: [
            _count(context, waiting, 'New', AppColors.primary),
            const VerticalDivider(width: 1),
            _count(context, active, 'In progress', AppColors.warning),
            const VerticalDivider(width: 1),
            _count(context, delivered, 'Delivered today', AppColors.success),
          ],
        ),
      ),
    );
  }

  Widget _count(BuildContext context, int count, String label, Color color) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            children: [
              LiveText(
                '$count',
                countUp: true,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: count == 0 ? AppColors.mutedForeground : color,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: AppText.detail),
              ),
            ],
          ),
        ),
      );
}
