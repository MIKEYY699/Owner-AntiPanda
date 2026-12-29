import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/orders_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/order_models.dart';
import '../../widgets/app_card.dart';
import '../../widgets/step_lines.dart';
import 'order_details_view.dart';
import '../../widgets/motion.dart';

const _flow = [
  OrderStatus.placed,
  OrderStatus.confirmed,
  OrderStatus.preparing,
  OrderStatus.onTheWay,
  OrderStatus.delivered,
];

bool isUnfinished(OrderModel order) =>
    !OrderStatus.finished.contains(order.status);

/// "4:12 PM" today, "12 Dec, 4:12 PM" before.
String orderTime(OrderModel order) {
  final now = DateTime.now(), placed = order.placedAt.toLocal();
  return DateUtils.isSameDay(now, placed) ? timeOf(placed) : dateTimeOf(placed);
}

void _open(OrderModel order) =>
    Get.to<void>(() => OrderDetailsView(order: order));

/// An order that still needs work: what to cook, and the next step.
/// The prices and the phone number are on its own page.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final customer = order.customerName?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        radius: 16,
        onTap: () => _open(order),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    customer.isEmpty ? '#${order.reference}' : customer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  money(order.total),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      if (customer.isNotEmpty) '#${order.reference}',
                      plural(order.itemCount, 'item'),
                      if (order.paymentMethod.isNotEmpty) order.paymentMethod,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.detail,
                  ),
                ),
                const SizedBox(width: 12),
                OrderAge(order: order),
              ],
            ),
            if (order.status != OrderStatus.placed) ...[
              const SizedBox(height: 12),
              OrderProgress(status: order.status),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(),
            ),
            OrderItems(order: order),
            if (order.deliveryAddress.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 34,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(order.deliveryAddress, style: AppText.detail),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            OrderActions(order: order),
          ],
        ),
      ),
    );
  }
}

/// How long ago an order came in. A new one turns red when it waits too long.
class OrderAge extends StatefulWidget {
  const OrderAge({super.key, required this.order});

  final OrderModel order;

  @override
  State<OrderAge> createState() => _OrderAgeState();
}

class _OrderAgeState extends State<OrderAge> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = DateTime.now().difference(widget.order.placedAt).inMinutes;
    final late = widget.order.status == OrderStatus.placed && minutes >= 5;
    return Text(
      minutes < 1
          ? 'Just now'
          : minutes < 60
          ? '$minutes min ago'
          : orderTime(widget.order),
      style: AppText.detail.copyWith(
        color: late ? AppColors.destructive : AppColors.foreground,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

/// A finished order, as one line in a list.
class OrderRow extends StatelessWidget {
  const OrderRow({
    super.key,
    required this.order,
    this.divider = false,
    this.timeOnly = false,
  });

  final OrderModel order;
  final bool divider;

  /// Below a heading that already names the day.
  final bool timeOnly;

  @override
  Widget build(BuildContext context) {
    final customer = order.customerName?.trim() ?? '';
    final cancelled = order.status == OrderStatus.cancelled;
    return Column(
      children: [
        if (divider) const Divider(indent: 16, endIndent: 16),
        InkWell(
          onTap: () => _open(order),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.isEmpty ? '#${order.reference}' : customer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.name,
                      ),
                      Text.rich(
                        TextSpan(
                          text:
                              '${timeOnly ? timeOf(order.placedAt) : orderTime(order)}'
                              ' · ${plural(order.itemCount, 'item')}',
                          children: [
                            if (order.status != OrderStatus.delivered)
                              TextSpan(
                                text: ' · ${OrderStatus.label(order.status)}',
                                style: cancelled
                                    ? TextStyle(color: AppColors.destructive)
                                    : null,
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.detail,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  money(order.total),
                  style: cancelled
                      ? AppText.name.copyWith(
                          color: AppColors.mutedForeground,
                          decoration: TextDecoration.lineThrough,
                        )
                      : AppText.name,
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class OrderProgress extends StatelessWidget {
  const OrderProgress({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrderSteps(status: status, color: AppColors.success),
        const SizedBox(height: 6),
        LiveText(
          OrderStatus.label(status),
          style: AppText.detail.copyWith(
            color: AppColors.success,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class OrderSteps extends StatelessWidget {
  const OrderSteps({super.key, required this.status, required this.color});

  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      StepLines(count: _flow.length, done: _flow.indexOf(status), color: color);
}

/// The dishes, with everything the kitchen has to know.
class OrderItems extends StatelessWidget {
  const OrderItems({super.key, required this.order, this.showPrices = false});

  final OrderModel order;
  final bool showPrices;

  @override
  Widget build(BuildContext context) {
    if (order.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text('Loading dishes…', style: AppText.detail),
      );
    }
    return Column(
      children: [
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '${item.quantity} ×',
                    style: AppText.name.copyWith(color: AppColors.primary),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: AppText.name),
                      if (item.modifiers.isNotEmpty)
                        Text(item.modifiers.join(', '), style: AppText.detail),
                      if (item.instructions.isNotEmpty)
                        Text(
                          'Note: ${item.instructions}',
                          style: AppText.detail.copyWith(
                            color: AppColors.warningText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (showPrices) ...[
                  const SizedBox(width: 12),
                  Text(money(item.lineTotal), style: AppText.name),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// The next step for an order, and "Reject" while it is still new.
class OrderActions extends StatefulWidget {
  const OrderActions({super.key, required this.order});

  final OrderModel order;

  @override
  State<OrderActions> createState() => _OrderActionsState();
}

class _OrderActionsState extends State<OrderActions> {
  bool _busy = false;

  Future<void> _change(String status) async {
    if (_busy) return; // a second tap would skip a step
    setState(() => _busy = true);
    await Get.find<OrdersController>().changeStatus(widget.order, status);
    // Until the new status is on screen, a tap would repeat the old step.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final next = OrderStatus.next(order.status);
    if (next == null) return const SizedBox.shrink();
    return Row(
      children: [
        if (order.status == OrderStatus.placed) ...[
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.destructive,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: _busy
                  ? null
                  : () async {
                      if (await confirmCancel()) {
                        await _change(OrderStatus.cancelled);
                      }
                    },
              child: const FittedBox(child: Text('Reject')),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          flex: 2,
          child: FilledButton(
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(0, 48)),
            ),
            onPressed: _busy ? null : () => _change(next),
            child: LiveText(
              OrderStatus.nextLabel(order.status),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

Future<bool> confirmCancel() => confirmDialog(
  'Cancel this order?',
  'The customer will see the order as cancelled.',
  confirmLabel: 'Cancel order',
  cancelLabel: 'Keep order',
);
