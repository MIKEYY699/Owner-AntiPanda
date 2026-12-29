import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controllers/orders_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../core/invoice_service.dart';
import '../../data/models/order_models.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_tile.dart';
import '../../widgets/summary_row.dart';
import '../../widgets/top_bar.dart';
import 'order_card.dart';
import '../../widgets/motion.dart';

/// Everything about one order. It keeps up with changes while open.
class OrderDetailsView extends StatelessWidget {
  const OrderDetailsView({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Obx(() {
              final current =
                  controller.orders.firstWhereOrNull(
                    (other) => other.id == order.id,
                  ) ??
                  order;
              return Column(
                children: [
                  AppTopBar(
                    title: '#${current.reference}',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  Expanded(child: _content(context, controller, current)),
                  if (isUnfinished(current))
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.border),
                        ),
                      ),
                      child: OrderActions(order: current),
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    OrdersController controller,
    OrderModel order,
  ) {
    final name = order.customerName?.trim() ?? '';
    final phone = order.customerPhone?.trim() ?? '';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: revealAll([
          _Status(order: order),
          _Card(
            icon: Icons.receipt_long_outlined,
            title: plural(order.itemCount, 'item'),
            children: [
              OrderItems(order: order, showPrices: true),
              const Padding(
                padding: EdgeInsets.only(top: 6, bottom: 12),
                child: Divider(),
              ),
              SummaryRow('Subtotal', money(order.subtotal)),
              if (order.discount > 0)
                SummaryRow(
                  order.couponCode == null
                      ? 'Discount'
                      : 'Discount (${order.couponCode})',
                  '- ${money(order.discount)}',
                  valueColor: AppColors.success,
                ),
              SummaryRow('Delivery', money(order.deliveryFee)),
              if (order.tax > 0) SummaryRow('Tax', money(order.tax)),
              if (order.serviceFee > 0)
                SummaryRow('Service fee', money(order.serviceFee)),
              const SizedBox(height: 4),
              SummaryRow(
                'Total',
                money(order.total),
                labelStyle: Theme.of(context).textTheme.titleLarge,
                valueStyle: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          _Card(
            icon: Icons.delivery_dining_outlined,
            title: 'Delivery',
            children: [
              if (name.isNotEmpty)
                _fact(Icons.person_outline_rounded, 'Customer', name),
              if (phone.isNotEmpty) _fact(Icons.phone_outlined, 'Phone', phone),
              if (order.deliveryAddress.isNotEmpty)
                _fact(
                  Icons.location_on_outlined,
                  'Address',
                  order.deliveryAddress,
                ),
              if (order.place case final place?)
                Padding(
                  padding: const EdgeInsets.only(left: 32, bottom: 14),
                  child: OutlinedButton.icon(
                    onPressed: () => _showOnMap(place),
                    icon: const Icon(Icons.map_outlined, size: 19),
                    label: const Text('Open in Maps'),
                  ),
                ),
              if (order.paymentMethod.isNotEmpty)
                _fact(Icons.payments_outlined, 'Payment', order.paymentMethod),
              _fact(
                Icons.schedule_rounded,
                'Placed',
                dateTimeOf(order.placedAt),
              ),
            ],
          ),
          if (order.status == OrderStatus.placed ||
              order.status == OrderStatus.delivered) ...[
            OutlinedButton.icon(
              onPressed: () => _invoice(order),
              icon: const Icon(Icons.print_outlined, size: 19),
              label: const Text('Print or share invoice'),
            ),
          ],
          // A new order has "Reject" next to "Accept" instead.
          if (order.status != OrderStatus.placed &&
              OrderStatus.canCancel(order.status)) ...[
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.destructive,
                minimumSize: const Size(0, 48),
              ),
              onPressed: () async {
                if (await confirmCancel()) {
                  await controller.changeStatus(order, OrderStatus.cancelled);
                }
              },
              child: const Text('Cancel order'),
            ),
          ],
        ]),
      ),
    );
  }

  /// Opens the phone's map app, with directions to the customer.
  Future<void> _showOnMap(LatLng place) async {
    try {
      final opened = await launchUrl(
        Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': '${place.latitude},${place.longitude}',
        }),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) showInfo('Could not open Maps on this phone.');
    } catch (e) {
      showError(e);
    }
  }

  Future<void> _invoice(OrderModel order) async {
    try {
      await InvoiceService.generate(
        order: order,
        restaurantName:
            Get.find<RestaurantController>().restaurant.value?.name ??
            'Restaurant',
        kind: order.status == OrderStatus.placed
            ? 'Customer Invoice'
            : 'Order Invoice',
      );
    } catch (e) {
      showError(e);
    }
  }

  Widget _fact(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 20, color: AppColors.mutedForeground),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.detail),
              // Can be copied, for example to call the customer.
              SelectableText(
                value,
                style: AppText.name.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Where the order is now, and what the owner should do.
class _Status extends StatelessWidget {
  const _Status({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final cancelled = order.status == OrderStatus.cancelled;
    final (icon, title, detail) = switch (order.status) {
      OrderStatus.placed => (
        Icons.notifications_active_outlined,
        'New order',
        'The customer is waiting for your answer.',
      ),
      OrderStatus.confirmed => (
        Icons.thumb_up_alt_outlined,
        'Accepted',
        'Start preparing it when the kitchen is ready.',
      ),
      OrderStatus.preparing => (
        Icons.soup_kitchen_outlined,
        'Being prepared',
        'Send it out as soon as it is ready.',
      ),
      OrderStatus.delivered => (
        Icons.check_circle_outline_rounded,
        'Delivered',
        'This order is complete.',
      ),
      OrderStatus.cancelled => (
        Icons.cancel_outlined,
        'Cancelled',
        'Nothing more to do.',
      ),
      _ => (
        Icons.delivery_dining_outlined,
        'On the way',
        'Mark it delivered at the door.',
      ),
    };
    final fresh = order.status == OrderStatus.placed;
    final (ink, soft) = cancelled
        ? (AppColors.destructive, AppColors.destructiveSoft)
        : fresh
        ? (AppColors.primary, AppColors.primarySoft)
        : (AppColors.success, AppColors.successSoft);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: soft),
        duration: Motion.of(context, Motion.slow),
        builder: (_, shade, child) =>
            AppCard(radius: 18, showBorder: false, color: shade, child: child!),
        child: Column(
          children: [
            FadeSwap(
              child: Row(
                key: ValueKey(title),
                children: [
                  IconTile(
                    icon,
                    size: 48,
                    color: ink,
                    background: AppColors.card,
                  ),
                  const SizedBox(width: 14),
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
            if (!cancelled) ...[
              const SizedBox(height: 16),
              OrderSteps(status: order.status, color: ink),
            ],
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppCard(
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );
}
