import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/menu_manager_controller.dart';
import '../../controllers/orders_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/notification_bell.dart';
import '../orders/order_card.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = Get.find<RestaurantController>();
    final orders = Get.find<OrdersController>();
    final menu = Get.find<MenuManagerController>();

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await rc.loadMine();
          await orders.load(silent: true);
          await menu.load(silent: true);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _Header(rc: rc),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PlatformBanner(rc: rc),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.storefront_rounded, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text('Restaurant status',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text('Customers see this on your restaurant card.',
                            style: TextStyle(color: AppColors.muted, fontSize: 13)),
                        const SizedBox(height: 12),
                        Obx(() => SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(value: 'open', label: Text('Open')),
                                  ButtonSegment(value: 'busy', label: Text('Busy')),
                                  ButtonSegment(value: 'closed', label: Text('Closed')),
                                ],
                                selected: {rc.restaurant.value?.status ?? 'open'},
                                showSelectedIcon: false,
                                onSelectionChanged: (s) => rc.setStatus(s.first),
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Obx(() => Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              icon: Icons.receipt_long,
                              label: "Today's orders",
                              value: '${orders.todayOrders.length}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              icon: Icons.payments,
                              label: "Today's sales",
                              value: money(orders.todayRevenue),
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      )),
                  const SizedBox(height: 12),
                  Obx(() => Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              icon: Icons.notifications_active,
                              label: 'Waiting for you',
                              value: '${orders.newCount}',
                              color: AppColors.warning,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              icon: Icons.restaurant_menu,
                              label: 'Dishes on menu',
                              value: '${menu.items.length}',
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      )),
                  SectionTitle(
                    'Recent orders',
                    trailing: TextButton(
                      onPressed: () => Get.find<HomeController>().changeTab(1),
                      child: const Text('See all'),
                    ),
                  ),
                  Obx(() {
                    final recent = orders.orders.take(4).toList();
                    if (orders.isLoading.value && recent.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                      );
                    }
                    if (recent.isEmpty) {
                      return const AppCard(
                        child: Text('No orders yet. They will appear here as soon as customers order.',
                            style: TextStyle(color: AppColors.muted)),
                      );
                    }
                    return Column(children: [for (final o in recent) OrderSummaryTile(order: o)]);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.rc});
  final RestaurantController rc;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, top + 18, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFC8421B), Color(0xFFE0623A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Obx(() {
        final name = rc.restaurant.value?.name ?? 'Your restaurant';
        final status = rc.restaurant.value?.status ?? 'open';
        final statusLabel = status == 'open'
            ? 'Open'
            : status == 'busy'
                ? 'Busy'
                : 'Closed';
        final statusColor = status == 'open'
            ? const Color(0xFFB9F6CA)
            : status == 'busy'
                ? const Color(0xFFFFE0A3)
                : const Color(0xFFFFCDD2);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset('assets/logo.png', fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DirectBite Owner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Manage your restaurant in one place',
                        style: TextStyle(color: Color(0xFFFBE9E4), fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Welcome back,',
              style: TextStyle(color: Color(0xFFF6D9D1), fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusLabel,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}
/// Shown only when the admin has not approved, or has paused/removed, this restaurant.
class _PlatformBanner extends StatelessWidget {
  const _PlatformBanner({required this.rc});

  final RestaurantController rc;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final restaurant = rc.restaurant.value;
      if (restaurant == null || restaurant.platformStatus == 'active') {
        return const SizedBox.shrink();
      }

      var title = 'Restaurant not live';
      var message = "Customers can't see your restaurant or order from it right now.";
      var icon = Icons.info_outline_rounded;
      var color = AppColors.danger;
      var soft = AppColors.dangerSoft;

      if (restaurant.platformStatus == 'pending') {
        title = 'Waiting for approval';
        message =
            "DirectBite is reviewing your restaurant. Customers can't see it or order from it yet. This screen updates by itself when it is approved.";
        icon = Icons.hourglass_top_rounded;
        color = AppColors.warning;
        soft = AppColors.warningSoft;
      } else if (restaurant.platformStatus == 'paused') {
        title = 'Restaurant paused';
        message =
            "DirectBite has paused your restaurant. Customers can't see it or place orders until it is switched back on.";
      } else if (restaurant.platformStatus == 'cancelled') {
        title = 'Restaurant removed';
        message = "DirectBite has removed your restaurant from the app. Customers can't see it.";
      }

      final reason = restaurant.statusReason?.trim() ?? '';
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: const TextStyle(color: AppColors.text, fontSize: 13),
                    ),
                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Note from DirectBite: $reason',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
