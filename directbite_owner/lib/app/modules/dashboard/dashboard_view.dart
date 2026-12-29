import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/menu_manager_controller.dart';
import '../../controllers/orders_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../data/models/order_models.dart';
import '../../data/models/restaurant_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/appearance_controls.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_tile.dart';
import '../../widgets/net_image.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/segment_tabs.dart';
import '../../widgets/tab_page.dart';
import '../orders/order_card.dart';
import '../restaurant/restaurant_form_view.dart';
import 'getting_ready.dart';
import 'order_counts.dart';
import 'quick_actions.dart';
import 'sales_card.dart';
import '../../widgets/motion.dart';

/// What needs the owner now, then how today is going.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = Get.find<RestaurantController>();
    final orders = Get.find<OrdersController>();
    final menu = Get.find<MenuManagerController>();
    final home = Get.find<HomeController>();

    return Obx(() {
      final restaurant = rc.restaurant.value;
      final waiting = orders.withStatus([OrderStatus.placed]);
      final recent = orders.orders
          .where((order) => order.status != OrderStatus.placed)
          .take(4)
          .toList();
      final loading = orders.isLoading.value && orders.orders.isEmpty;
      final hasDishes = menu.isLoading.value || menu.items.isNotEmpty;
      final status = restaurant?.platformStatus;

      final needsSteps =
          restaurant != null &&
          GettingReady.isNeeded(restaurant, hasDishes: hasDishes);

      final children = <Widget>[
        if (restaurant != null) ...[
          if (status != 'active' && status != 'pending')
            _part('not-live', _NotLive(restaurant: restaurant)),
          // Before approval nobody can order, so there is nothing to open.
          if (status != 'pending')
            _part(
              'open',
              _OpenOrClosed(restaurant: restaurant, onChanged: rc.setStatus),
            ),
          if (needsSteps)
            _part(
              'steps',
              GettingReady(
                restaurant: restaurant,
                hasDishes: hasDishes,
                onPlace: () => Get.to<void>(
                  () =>
                      const RestaurantFormView.edit(RestaurantSection.location),
                ),
                onPhoto: () => Get.to<void>(
                  () => const RestaurantFormView.edit(RestaurantSection.photo),
                ),
                onMenu: () => home.changeTab(2),
              ),
            ),
        ],
        if (orders.orders.isNotEmpty)
          _part(
            'counts',
            OrderCounts(
              waiting: waiting.length,
              active: orders.withStatus(OrderStatus.active).length,
              delivered: orders
                  .withStatus([OrderStatus.delivered])
                  .where(
                    (order) => DateUtils.isSameDay(
                      order.placedAt.toLocal(),
                      DateTime.now(),
                    ),
                  )
                  .length,
              onTap: () => home.changeTab(1),
            ),
          ),
        if (waiting.isNotEmpty)
          _part('waiting', const _Title('Waiting for you'), gap: 0),
        for (final order in waiting)
          _part('waiting ${order.id}', OrderCard(order: order), gap: 0),
        if (loading)
          _part('loading', const PulseBox(height: 200, radius: 16))
        else if (orders.orders.isNotEmpty)
          _part('sales', SalesCard(days: orders.weekSales))
        else if (status == 'active' && !needsSteps)
          _part(
            'ready',
            const EmptyState(
              icon: Icons.notifications_active_outlined,
              title: 'You are ready for orders',
              message: 'Your first order shows up here, and your phone rings.',
            ),
          ),
        if (restaurant != null)
          _part(
            'shortcuts',
            const Column(children: [_Title('Shortcuts'), QuickActions()]),
          ),
        if (recent.isNotEmpty)
          _part(
            'recent',
            _Title(
              'Recent orders',
              action: TextButton(
                onPressed: () => home.changeTab(1),
                child: const Text('See all'),
              ),
            ),
            gap: 0,
          ),
        for (final (index, order) in recent.indexed)
          OrderRow(
            key: ValueKey('recent ${order.id}'),
            order: order,
            divider: index > 0,
          ),
      ];

      return TabPage(
        title: restaurant?.name ?? 'Your restaurant',
        // With large text, the name needs the room.
        leading: MediaQuery.textScalerOf(context).scale(10) > 13
            ? null
            : NetImage(
                url: restaurant?.image ?? '',
                width: 44,
                height: 44,
                icon: Icons.storefront_rounded,
              ),
        actions: const [AppearanceButton(), NotificationBell()],
        child: RefreshList(
          onRefresh: () async {
            await rc.loadMine();
            await orders.load(silent: true);
            await menu.load(silent: true);
          },
          itemCount: 1,
          itemBuilder: (_, _) => LiveColumn(children: children),
        ),
      );
    });
  }
}

/// One block of the page. The key lets it open and close by itself.
Widget _part(String key, Widget child, {double gap = 12}) => Padding(
  key: ValueKey(key),
  padding: EdgeInsets.fromLTRB(16, 0, 16, gap),
  child: child,
);

class _Title extends StatelessWidget {
  const _Title(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: action == null ? 16 : 8, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?action,
        ],
      ),
    );
  }
}

class _OpenOrClosed extends StatelessWidget {
  const _OpenOrClosed({required this.restaurant, required this.onChanged});

  final RestaurantModel restaurant;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final (title, detail, icon, color, soft) = switch (restaurant.status) {
      'busy' => (
        'You are busy',
        'Customers can order, and see that you are busy.',
        Icons.local_fire_department_rounded,
        AppColors.warning,
        AppColors.warningSoft,
      ),
      'closed' => (
        'You are closed',
        'Customers cannot order.',
        Icons.nightlight_round,
        AppColors.destructive,
        AppColors.destructiveSoft,
      ),
      _ => (
        'You are open',
        restaurant.closesAt.isEmpty
            ? 'Customers can order.'
            : 'Customers can order. You close at ${restaurant.closesAt}.',
        Icons.storefront_rounded,
        AppColors.success,
        AppColors.successSoft,
      ),
    };
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: soft),
      duration: Motion.of(context),
      builder: (_, shade, child) =>
          AppCard(radius: 20, showBorder: false, color: shade, child: child!),
      child: Column(
        children: [
          FadeSwap(
            child: Row(
              key: ValueKey(title),
              children: [
                IconTile(
                  icon,
                  size: 48,
                  color: color,
                  background: AppColors.card,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        detail,
                        style: AppText.detail.copyWith(
                          color: AppColors.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SegmentTabs<String>(
            options: const {'open': 'Open', 'busy': 'Busy', 'closed': 'Closed'},
            selected: restaurant.status,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Only while DirectBite has stopped this restaurant.
class _NotLive extends StatelessWidget {
  const _NotLive({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (restaurant.platformStatus) {
      'paused' => (
        'Restaurant paused',
        'DirectBite has paused your restaurant. Customers cannot see it or '
            'order until it is switched back on.',
      ),
      'cancelled' => (
        'Restaurant removed',
        'DirectBite has removed your restaurant from the app.',
      ),
      _ => (
        'Restaurant not live',
        'Customers cannot see your restaurant or order right now.',
      ),
    };
    final color = AppColors.destructive;
    final reason = restaurant.statusReason?.trim() ?? '';
    final body = AppText.detail.copyWith(color: AppColors.foreground);
    return AppCard(
      radius: 16,
      showBorder: false,
      color: AppColors.destructiveSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 21, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.name.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(message, style: body),
                if (reason.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Note from DirectBite: $reason',
                    style: body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
