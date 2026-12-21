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
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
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
                emptyMessage: 'Accepted orders appear here until they are delivered.',
              ),
              _OrderList(
                orders: controller.withStatus(OrderStatus.finished),
                emptyTitle: 'No completed orders yet',
                emptyMessage: 'Delivered and cancelled orders are kept here.',
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({required this.orders, required this.emptyTitle, required this.emptyMessage});

  final List<OrderModel> orders;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return RefreshIndicator(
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
                    title: emptyTitle,
                    message: emptyMessage,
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
    );
  }
}
