import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controllers/orders_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/order_models.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/net_image.dart';
import '../../widgets/segment_tabs.dart';
import '../../widgets/tab_page.dart';
import 'order_card.dart';
import '../../widgets/motion.dart';

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return DefaultTabController(
      length: 3,
      child: TabPage(
        title: 'Orders',
        child: Obx(() {
          final fresh = controller.withStatus([OrderStatus.placed]);
          final active = controller.withStatus(OrderStatus.active);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: _Tabs(fresh: fresh.length, active: active.length),
              ),
              Expanded(
                child: FadeSwap(
                  fill: true,
                  child: controller.isLoading.value && controller.orders.isEmpty
                      ? const LoadingList(rowHeight: 150, rows: 3)
                      : TabBarView(
                          children: [
                            if (controller.orders.isEmpty)
                              const _HowItWorks()
                            else
                              _OrderList(
                                orders: fresh,
                                icon: Icons.notifications_none_rounded,
                                emptyTitle: 'No new orders',
                                emptyMessage:
                                    'New orders show up here right away.',
                              ),
                            _OrderList(
                              orders: active,
                              icon: Icons.soup_kitchen_outlined,
                              emptyTitle: 'Nothing in progress',
                              emptyMessage:
                                  'Accepted orders stay here until delivered.',
                            ),
                            _OrderList(
                              orders: controller.withStatus(
                                OrderStatus.finished,
                              ),
                              icon: Icons.receipt_long_outlined,
                              emptyTitle: 'No past orders yet',
                              emptyMessage: 'Delivered and cancelled orders are kept here.',
                              past: true,
                            ),
                          ],
                        ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.fresh, required this.active});

  final int fresh;
  final int active;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, int count) => Tab(
      height: 40,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: LiveText(count > 0 ? '$label  $count' : label),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        indicator: segmentDecoration(true),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerHeight: 0,
        splashBorderRadius: BorderRadius.circular(10),
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        labelStyle: segmentTextStyle,
        unselectedLabelStyle: segmentTextStyle,
        labelColor: AppColors.foreground,
        unselectedLabelColor: AppColors.mutedForeground,
        tabs: [tab('New', fresh), tab('In progress', active), tab('Past', 0)],
      ),
    );
  }
}

class _OrderList extends StatefulWidget {
  const _OrderList({
    required this.orders,
    required this.icon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.past = false,
  });

  final List<OrderModel> orders;
  final IconData icon;
  final String emptyTitle;
  final String emptyMessage;

  /// Past orders are short lines with a search field above them.
  final bool past;

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(OrderModel order, String query) => [
    order.reference,
    order.customerName ?? '',
    order.customerPhone ?? '',
    order.deliveryAddress,
    order.paymentMethod,
    order.couponCode ?? '',
    ...order.items.map((item) => item.name),
  ].join(' ').toLowerCase().contains(query);

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final orders = query.isEmpty
        ? widget.orders
        : widget.orders.where((order) => _matches(order, query)).toList();
    final rows = widget.past ? _byDay(orders) : orders;
    return Column(
      children: [
        if (widget.past && widget.orders.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: AppSearchField(
              controller: _search,
              hint: 'Search by name, number or dish',
              onChanged: (_) => setState(() {}),
            ),
          ),
        Expanded(
          child: RevealScope(
            child: !widget.past
                ? RefreshList(
                    onRefresh: () =>
                        Get.find<OrdersController>().load(silent: true),
                    itemCount: 1,
                    // An order that moves on closes, and the rest moves up.
                    itemBuilder: (_, _) => LiveColumn(
                      children: [
                        if (orders.isEmpty)
                          KeyedSubtree(
                            key: const ValueKey('empty'),
                            child: _empty(false),
                          ),
                        for (final order in orders)
                          Padding(
                            key: ValueKey(order.id),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: OrderCard(order: order),
                          ),
                      ],
                    ),
                  )
                : RefreshList(
                    onRefresh: () =>
                        Get.find<OrdersController>().load(silent: true),
                    itemCount: rows.isEmpty ? 1 : rows.length,
                    itemBuilder: (context, i) {
                      if (rows.isEmpty) return _empty(query.isNotEmpty);
                      final row = rows[i];
                      if (row is _Day) {
                        return Reveal(
                          id: row.date,
                          index: i,
                          child: _DayTitle(day: row, first: i == 0),
                        );
                      }
                      final order = row as OrderModel;
                      return Reveal(
                        key: ValueKey(order.id),
                        id: order.id,
                        index: i,
                        child: OrderRow(
                          order: order,
                          timeOnly: true,
                          divider: rows[i - 1] is OrderModel,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  /// Each day as a heading, followed by its orders.
  List<Object> _byDay(List<OrderModel> orders) {
    final rows = <Object>[];
    _Day? day;
    for (final order in orders) {
      final date = DateUtils.dateOnly(order.placedAt.toLocal());
      if (day == null || day.date != date) {
        day = _Day(date);
        rows.add(day);
      }
      if (order.status == OrderStatus.delivered) {
        day.sales += order.total;
      }
      rows.add(order);
    }
    return rows;
  }

  Widget _empty(bool searching) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: EmptyState(
      icon: searching ? Icons.search_off_rounded : widget.icon,
      title: searching ? 'No matching orders' : widget.emptyTitle,
      message: searching
          ? 'Try another name, number or dish.'
          : widget.emptyMessage,
    ),
  );
}

class _Day {
  _Day(this.date);

  final DateTime date;
  int sales = 0;
}

class _DayTitle extends StatelessWidget {
  const _DayTitle({required this.day, required this.first});

  final _Day day;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final label = switch (DateUtils.dateOnly(day.date)) {
      final date when date == today => 'Today',
      final date
          when date == DateTime(today.year, today.month, today.day - 1) =>
        'Yesterday',
      final date => DateFormat('EEEE, d MMM').format(date),
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(16, first ? 8 : 24, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (day.sales > 0)
            Text('${money(day.sales)} delivered', style: AppText.detail),
        ],
      ),
    );
  }
}

/// Until the first order ever: what will happen when it comes.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const _steps = [
    (
      Icons.notifications_active_outlined,
      'An order comes in',
      'Your phone rings, and the order shows up on this page.',
    ),
    (
      Icons.check_rounded,
      'You accept it',
      'Check the dishes and the address first. You can also reject it.',
    ),
    (
      Icons.soup_kitchen_outlined,
      'You prepare it',
      'Tap "Start preparing", so the customer knows.',
    ),
    (
      Icons.delivery_dining_outlined,
      'You deliver it',
      'Tap "Out for delivery", then "Mark delivered" at the door.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return RefreshList(
      onRefresh: () => Get.find<OrdersController>().load(silent: true),
      itemCount: 1,
      itemBuilder: (context, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: AppCard(
          radius: 16,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How your first order works',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 18),
              for (final (index, (icon, title, detail)) in _steps.indexed)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                          if (index < _steps.length - 1)
                            Expanded(
                              child: Container(
                                width: 2,
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                color: AppColors.border,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppText.name),
                              Text(detail, style: AppText.detail),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
