import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/orders_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../core/invoice_service.dart';
import '../../data/models/order_models.dart';
import '../../widgets/common_widgets.dart';

/// Colours for each order status.
StatusPill orderStatusPill(String status) {
  Color fg;
  Color bg;
  switch (status) {
    case OrderStatus.placed:
      fg = AppColors.primary;
      bg = AppColors.primarySoft;
      break;
    case OrderStatus.delivered:
      fg = AppColors.success;
      bg = AppColors.successSoft;
      break;
    case OrderStatus.cancelled:
      fg = AppColors.danger;
      bg = AppColors.dangerSoft;
      break;
    default:
      fg = AppColors.warning;
      bg = AppColors.warningSoft;
  }
  return StatusPill(text: OrderStatus.label(status), color: fg, background: bg);
}

Color orderCardAccent(String status) {
  switch (status) {
    case OrderStatus.placed:
      return Colors.deepOrange;
    case OrderStatus.confirmed:
    case OrderStatus.preparing:
      return AppColors.warning;
    case OrderStatus.onTheWay:
      return Colors.blue;
    case OrderStatus.delivered:
      return AppColors.success;
    case OrderStatus.cancelled:
      return AppColors.danger;
    default:
      return AppColors.border;
  }
}

Color orderCardBackground(String status) =>
    Color.alphaBlend(orderCardAccent(status).withAlpha(14), AppColors.surface);

/// Full order card with action buttons (Orders tab).
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});

  final OrderModel order;

  Future<void> _cancel(OrdersController controller) async {
    final ok = await confirmDialog(
      'Cancel this order?',
      'The customer will see the order as cancelled.',
      confirmLabel: 'Cancel order',
    );
    if (ok) controller.changeStatus(order, OrderStatus.cancelled);
  }

  Future<void> _invoice() async {
    final restaurant = Get.find<RestaurantController>().restaurant.value;
    final name = restaurant?.name ?? 'Restaurant';
    final kind = order.status == OrderStatus.placed
        ? 'Customer Invoice'
        : 'Order Invoice';
    try {
      await InvoiceService.generate(
        order: order,
        restaurantName: name,
        kind: kind,
      );
    } catch (e) {
      showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    final next = OrderStatus.next(order.status);
    final name = order.customerName;
    final phone = order.customerPhone;
    final accent = orderCardAccent(order.status);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      backgroundColor: orderCardBackground(order.status),
      borderColor: accent.withAlpha(100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${order.reference}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateTimeOf(order.placedAt),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(order.total),
                    style: TextStyle(
                      color: accent,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  orderStatusPill(order.status),
                ],
              ),
            ],
          ),
          const Divider(height: 22),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity} × ${item.name}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        money(item.lineTotal),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                  if (item.modifiers.isNotEmpty)
                    Text(
                      item.modifiers.join(', '),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  if (item.instructions.isNotEmpty)
                    Text(
                      'Note: ${item.instructions}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
          if (order.items.isEmpty)
            const Text(
              'Loading dishes…',
              style: TextStyle(color: AppColors.muted),
            ),
          const Divider(height: 22),
          if ((name != null && name.isNotEmpty) ||
              (phone != null && phone.isNotEmpty))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      [
                        if (name != null && name.isNotEmpty) name,
                        if (phone != null && phone.isNotEmpty) phone,
                      ].join(' · '),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.place_outlined,
                size: 18,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(order.deliveryAddress)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 18,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.couponCode == null
                      ? order.paymentMethod
                      : '${order.paymentMethod} · code ${order.couponCode}',
                ),
              ),
            ],
          ),
          if (order.status == OrderStatus.placed ||
              order.status == OrderStatus.delivered) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _invoice,
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: Text(
                  order.status == OrderStatus.placed
                      ? 'Customer invoice'
                      : 'Generate invoice',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ),
          ],
          if (next != null || OrderStatus.canCancel(order.status)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (OrderStatus.canCancel(order.status))
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _cancel(controller),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        minimumSize: const Size.fromHeight(46),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                if (next != null && OrderStatus.canCancel(order.status))
                  const SizedBox(width: 10),
                if (next != null)
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => controller.changeStatus(order, next),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(OrderStatus.nextLabel(order.status)),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Small one-line version (dashboard "Recent orders").
class OrderSummaryTile extends StatelessWidget {
  const OrderSummaryTile({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      backgroundColor: orderCardBackground(order.status),
      borderColor: orderCardAccent(order.status).withAlpha(100),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${order.reference}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  '${timeOf(order.placedAt)} · ${order.itemCount} items',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                money(order.total),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              orderStatusPill(order.status),
            ],
          ),
        ],
      ),
    );
  }
}
