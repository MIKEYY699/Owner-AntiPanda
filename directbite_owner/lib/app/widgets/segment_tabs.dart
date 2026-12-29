import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import 'motion.dart';

/// One choice out of a few, all visible at once.
class SegmentTabs<T> extends StatelessWidget {
  const SegmentTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final values = options.keys.toList();
    final at = values.indexOf(selected);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          if (at >= 0)
            Positioned.fill(
              child: AnimatedAlign(
                duration: Motion.of(context),
                curve: Motion.curve,
                alignment: Alignment(
                  values.length < 2 ? 0 : 2 * at / (values.length - 1) - 1,
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / values.length,
                  heightFactor: 1,
                  child: DecoratedBox(decoration: segmentDecoration(true)),
                ),
              ),
            ),
          Row(
            children: [
              for (final MapEntry(key: value, value: label) in options.entries)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(value),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedDefaultTextStyle(
                            duration: Motion.of(context),
                            style: segmentTextStyle.copyWith(
                              color: value == selected
                                  ? AppColors.foreground
                                  : AppColors.mutedForeground,
                            ),
                            child: Text(label),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

const segmentTextStyle = TextStyle(
  fontFamily: 'PlusJakartaSans',
  fontSize: 13,
  fontWeight: FontWeight.w700,
);

BoxDecoration segmentDecoration(bool selected) => BoxDecoration(
  // In dark mode the card colour is darker than the track behind it.
  color: !selected
      ? Colors.transparent
      : AppColors.isDark
      ? AppColors.inverse
      : AppColors.card,
  borderRadius: BorderRadius.circular(10),
  boxShadow: selected
      ? [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ]
      : null,
);
