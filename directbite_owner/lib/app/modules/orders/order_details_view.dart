import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/orders_controller.dart';
import '../../data/models/order_models.dart';
import 'order_card.dart';

class OrderDetailsView extends StatelessWidget {
  const OrderDetailsView({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return Scaffold(
      appBar: AppBar(title: Text('Order #${order.reference}')),
      body: SafeArea(
        child: Obx(() {
          final index = controller.orders.indexWhere(
            (item) => item.id == order.id,
          );
          final currentOrder = index == -1 ? order : controller.orders[index];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: OrderCard(order: currentOrder),
          );
        }),
      ),
    );
  }
}
