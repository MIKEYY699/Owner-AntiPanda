import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/orders_controller.dart';
import '../../core/app_theme.dart';
import '../../data/models/order_models.dart';
import '../../widgets/common_widgets.dart';
import 'order_card.dart';

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: buildAppBar(
          title: 'Orders',
          showBack: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Obx(() {
              final fresh = controller.withStatus([OrderStatus.placed]).length;
              final active = controller.withStatus(OrderStatus.active).length;
              return TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.muted,
                indicatorColor: AppColors.primary,
                tabs: [
                  Tab(text: 'New ($fresh)'),
                  Tab(text: 'In progress ($active)'),
                  const Tab(text: 'Completed'),
                ],
              );
            }),
          ),
        ),
        body: Obx(() {
          if (controller.isLoading.value && controller.orders.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          return TabBarView(
            children: [
              _OrderList(
                orders: controller.withStatus([OrderStatus.placed]),
                emptyTitle: 'No new orders',
                emptyMessage: 'New orders show up here instantly.',
              ),
              _OrderList(
                orders: controller.withStatus(OrderStatus.active),
                emptyTitle: 'Nothing in progress',
                emptyMessage:
                    'Accepted orders appear here until they are delivered.',
              ),
              _OrderList(
                orders: controller.withStatus(OrderStatus.finished),
                emptyTitle: 'No completed orders yet',
                emptyMessage: 'Delivered and cancelled orders are kept here.',
                searchable: true,
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _OrderList extends StatefulWidget {
  const _OrderList({
    required this.orders,
    required this.emptyTitle,
    required this.emptyMessage,
    this.searchable = false,
  });

  final List<OrderModel> orders;
  final String emptyTitle;
  final String emptyMessage;
  final bool searchable;

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    final query = _searchQuery;
    final orders = widget.orders.where((order) {
      if (query.isEmpty) return true;
      final searchableText = [
        order.reference,
        order.customerName ?? '',
        order.customerPhone ?? '',
        order.deliveryAddress,
        order.paymentMethod,
        order.couponCode ?? '',
        ...order.items.map((item) => item.name),
      ].join(' ').toLowerCase();
      return searchableText.contains(query);
    }).toList();

    return Column(
      children: [
        if (widget.searchable)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              decoration: inputDeco('Search order history', icon: Icons.search)
                  .copyWith(
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
              onChanged: (value) =>
                  setState(() => _searchQuery = value.trim().toLowerCase()),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => controller.load(silent: true),
            child: orders.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 420,
                        child: EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: query.isEmpty
                              ? widget.emptyTitle
                              : 'No matching orders',
                          message: query.isEmpty
                              ? widget.emptyMessage
                              : 'Try another order number or customer detail.',
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: orders.length,
                    itemBuilder: (context, i) => OrderCard(order: orders[i]),
                  ),
          ),
        ),
      ],
    );
  }
}
