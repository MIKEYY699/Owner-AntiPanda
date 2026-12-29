import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../controllers/orders_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/motion.dart';

/// Today's sales, with the days before as bars. Tap a day to see its figures.
class SalesCard extends StatefulWidget {
  const SalesCard({super.key, required this.days});

  /// Today is the last one.
  final List<DaySales> days;

  @override
  State<SalesCard> createState() => _SalesCardState();
}

class _SalesCardState extends State<SalesCard> {
  static const _barHeight = 72.0;

  /// Null is today, also after midnight.
  DateTime? _picked;

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final text = Theme.of(context).textTheme;
    final selected = days.lastWhere(
      (day) => day.day == _picked,
      orElse: () => days.last,
    );
    final top = days.fold(
      0,
      (most, day) => day.sales > most ? day.sales : most,
    );
    final total = days.fold(0, (sum, day) => sum + day.sales);
    return AppCard(
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LiveText(
            selected == days.last
                ? 'Sales today'
                : 'Sales on ${DateFormat('EEEE, d MMM').format(selected.day)}',
            style: AppText.detail,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: LiveText(
                  money(selected.sales),
                  countUp: true,
                  style: text.displaySmall,
                ),
              ),
              LiveText(plural(selected.orders, 'order'), style: AppText.name),
            ],
          ),
          if (days.length > 1) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                for (final day in days)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: day == selected,
                      label:
                          '${DateFormat('EEEE').format(day.day)}: '
                          '${money(day.sales)}, ${plural(day.orders, 'order')}',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(
                          () => _picked = day == days.last ? null : day.day,
                        ),
                        child: _bar(day, day == selected, top),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${money(total)} in the last ${days.length} days',
              style: AppText.detail,
            ),
          ],
        ],
      ),
    );
  }

  Widget _bar(DaySales day, bool selected, int top) {
    final height = top == 0 ? 0.0 : _barHeight * day.sales / top;
    return Column(
      children: [
        Container(
          height: _barHeight,
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: TweenAnimationBuilder<double>(
            // A day with a small sale must still differ from one without.
            tween: Tween(
              begin: 0,
              end: day.sales > 0 && height < 3 ? 3 : height,
            ),
            duration: Motion.of(context, const Duration(milliseconds: 800)),
            curve: Motion.curve,
            builder: (_, height, child) =>
                SizedBox(height: height, child: child),
            child: AnimatedContainer(
              duration: Motion.of(context),
              width: 22,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.5),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            DateFormat('E').format(day.day),
            style: AppText.detail.copyWith(
              color: selected ? AppColors.foreground : null,
              fontWeight: selected ? FontWeight.w700 : null,
            ),
          ),
        ),
      ],
    );
  }
}
