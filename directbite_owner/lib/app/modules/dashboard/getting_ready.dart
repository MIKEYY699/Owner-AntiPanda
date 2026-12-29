import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../data/models/restaurant_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/motion.dart';

enum _State { done, current, waiting, later }

/// The steps between signing up and the first order. The next one is open,
/// with a button that starts it.
class GettingReady extends StatelessWidget {
  const GettingReady({
    super.key,
    required this.restaurant,
    required this.hasDishes,
    required this.onPlace,
    required this.onPhoto,
    required this.onMenu,
  });

  final RestaurantModel restaurant;
  final bool hasDishes;
  final VoidCallback onPlace;
  final VoidCallback onPhoto;
  final VoidCallback onMenu;

  static bool isNeeded(RestaurantModel restaurant, {required bool hasDishes}) =>
      !hasDishes ||
      restaurant.place == null ||
      restaurant.image.isEmpty ||
      restaurant.platformStatus == 'pending';

  @override
  Widget build(BuildContext context) {
    final hasPlace = restaurant.place != null;
    final hasPhoto = restaurant.image.isNotEmpty;
    final approved = restaurant.platformStatus != 'pending';
    final done = [
      true,
      hasPlace,
      hasPhoto,
      hasDishes,
      approved,
    ].where((x) => x).length;
    final reason = restaurant.statusReason?.trim() ?? '';
    return AppCard(
      radius: 20,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _Header(
            done: done,
            next: !hasPlace
                ? 'Next: put it on the map'
                : !hasPhoto
                ? 'Next: add a photo'
                : !hasDishes
                ? 'Next: add your dishes'
                : 'Your part is done. We are checking your restaurant.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
            child: Column(
              children: [
                const _Step(
                  number: 1,
                  title: 'Create your restaurant',
                  state: _State.done,
                ),
                _Step(
                  number: 2,
                  title: 'Put it on the map',
                  detail: 'Only restaurants in the town can be approved.',
                  state: hasPlace ? _State.done : _State.current,
                  action: 'Open the map',
                  onTap: onPlace,
                ),
                _Step(
                  number: 3,
                  title: 'Add a photo',
                  detail: 'It is the first thing customers see.',
                  state: hasPhoto
                      ? _State.done
                      : hasPlace
                      ? _State.current
                      : _State.later,
                  action: 'Add a photo',
                  onTap: onPhoto,
                ),
                _Step(
                  number: 4,
                  title: 'Add your dishes',
                  detail: 'Customers can only order what is on your menu.',
                  state: hasDishes
                      ? _State.done
                      : hasPlace && hasPhoto
                      ? _State.current
                      : _State.later,
                  action: 'Go to your menu',
                  onTap: onMenu,
                ),
                _Step(
                  number: 5,
                  title: approved
                      ? 'Approved by DirectBite'
                      : 'Approval by DirectBite',
                  detail: reason.isEmpty
                      ? 'We are checking your restaurant. Customers see it as '
                            'soon as it is approved.'
                      : 'Note from DirectBite: $reason',
                  state: approved ? _State.done : _State.waiting,
                  last: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.done, required this.next});

  final int done;
  final String next;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryFill, AppColors.primaryPressed],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Get ready for orders',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                LiveText(
                  next,
                  style: AppText.detail.copyWith(
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Semantics(
            label: '$done of 4 steps done',
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: 58,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: done / 5),
                    duration: Motion.of(
                      context,
                      const Duration(milliseconds: 900),
                    ),
                    curve: Motion.curve,
                    builder: (_, value, _) => CircularProgressIndicator(
                      value: value,
                      strokeWidth: 5,
                      strokeCap: StrokeCap.round,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: FittedBox(
                      child: Text(
                        '$done/5',
                        style: AppText.name.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.state,
    this.detail = '',
    this.action = '',
    this.onTap,
    this.last = false,
  });

  final int number;
  final String title;
  final String detail;
  final _State state;

  /// On the button, while this is the current step.
  final String action;
  final VoidCallback? onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final done = state == _State.done;
    final current = state == _State.current;
    // A later step can already be started from its row.
    final tappable = !done && !current && onTap != null;
    return InkWell(
      onTap: tappable ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedSize(
        duration: Motion.of(context),
        curve: Motion.curve,
        alignment: Alignment.topCenter,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  _dot(),
                  if (!last)
                    Expanded(
                      child: AnimatedContainer(
                        duration: Motion.of(context, Motion.slow),
                        width: 2.5,
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        decoration: BoxDecoration(
                          color: done ? AppColors.success : AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 6, bottom: last ? 16 : 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: done
                            ? AppText.name.copyWith(
                                color: AppColors.mutedForeground,
                                fontWeight: FontWeight.w600,
                              )
                            : AppText.name,
                      ),
                      if (!done && detail.isNotEmpty)
                        Text(detail, style: AppText.detail),
                      if (current) ...[
                        const SizedBox(height: 12),
                        FilledButton(
                          style: const ButtonStyle(
                            minimumSize: WidgetStatePropertyAll(Size(0, 44)),
                          ),
                          onPressed: onTap,
                          child: Text(action),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (tappable)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot() {
    final (fill, line, child) = switch (state) {
      _State.done => (
        AppColors.successFill,
        AppColors.successFill,
        const Icon(Icons.check_rounded, size: 18, color: Colors.white),
      ),
      _State.current => (
        AppColors.primaryFill,
        AppColors.primaryFill,
        _number(Colors.white),
      ),
      _State.waiting => (
        AppColors.warningSoft,
        AppColors.warning,
        Icon(Icons.hourglass_top_rounded, size: 16, color: AppColors.warning),
      ),
      _State.later => (
        AppColors.card,
        AppColors.border,
        _number(AppColors.mutedForeground),
      ),
    };
    return Semantics(
      label: switch (state) {
        _State.done => 'Done',
        _State.current => 'Next step',
        _State.waiting => 'Waiting',
        _State.later => 'To do',
      },
      excludeSemantics: true,
      child: Pop(
        child: Container(
          key: ValueKey(state),
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: line, width: 2),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _number(Color color) => Text(
    '$number',
    textScaler: TextScaler.noScaling,
    style: AppText.name.copyWith(fontSize: 14, height: 1, color: color),
  );
}
