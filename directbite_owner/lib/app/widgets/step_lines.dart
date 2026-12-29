import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import 'motion.dart';

/// How far something has come, as short lines. [done] counts from zero.
class StepLines extends StatelessWidget {
  const StepLines({
    super.key,
    required this.count,
    required this.done,
    this.color,
  });

  final int count;
  final int done;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        spacing: 4,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: AnimatedContainer(
                duration: Motion.of(context, Motion.slow),
                curve: Motion.curve,
                height: 4,
                decoration: BoxDecoration(
                  color: i <= done
                      ? color ?? AppColors.primary
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
