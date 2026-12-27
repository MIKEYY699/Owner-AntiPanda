import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../controllers/orders_controller.dart';
import '../core/helpers.dart';
import '../modules/orders/order_details_view.dart';

/// Keeps the owner's notifications up to date.
class NotificationService extends GetxService {
  final items = <Map<String, dynamic>>[].obs;

  StreamSubscription<AuthState>? _auth;
  StreamSubscription<List<Map<String, dynamic>>>? _rows;
  String? _userId;

  int get unread => items.where((n) => n['is_read'] != true).length;

  @override
  void onInit() {
    super.onInit();
    final client = Supabase.instance.client;
    _auth = client.auth.onAuthStateChange.listen(
      (state) => _listen(state.session?.user.id),
      onError: (_) {},
    );
    _listen(client.auth.currentUser?.id);
  }

  void _listen(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _rows?.cancel();
    items.clear();
    if (userId == null) return;
    _rows = Supabase.instance.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(30)
        .listen(
          (rows) => items.assignAll(rows),
          onError: (e) => debugPrint('Notifications error: $e'),
        );
  }

  Future<void> markAllRead() async {
    final userId = _userId;
    if (userId == null || unread == 0) return;
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (e) {
      debugPrint('Could not mark as read: $e');
    }
  }

  @override
  void onClose() {
    _auth?.cancel();
    _rows?.cancel();
    super.onClose();
  }
}

/// Bell button with a red number. Tap it to see the list.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<NotificationService>();
    return Obx(() {
      final count = service.unread;
      return IconButton(
        tooltip: 'Notifications',
        onPressed: () {
          service.markAllRead();
          showModalBottomSheet(
            context: context,
            showDragHandle: true,
            builder: (_) => const _NotificationList(),
          );
        },
        icon: Badge(
          label: Text('$count'),
          isLabelVisible: count > 0,
          child: const Icon(
            Icons.notifications_none_rounded,
            color: Colors.white,
          ),
        ),
      );
    });
  }
}

class _NotificationList extends StatelessWidget {
  const _NotificationList();

  @override
  Widget build(BuildContext context) {
    final service = Get.find<NotificationService>();
    return Obx(() {
      final items = service.items.toList();
      if (items.isEmpty) {
        return const SizedBox(
          height: 160,
          child: Center(child: Text('You’re all caught up')),
        );
      }
      return ListView.builder(
        itemCount: items.length,
        itemBuilder: (_, i) {
          final n = items[i];
          final time = DateTime.parse(n['created_at'] as String).toLocal();
          return ListTile(
            leading: const Icon(Icons.receipt_long),
            title: Text(n['title'] as String),
            subtitle: Text(
              '${n['message']}\n${DateFormat('d MMM, h:mm a').format(time)}',
            ),
            isThreeLine: true,
            onTap: () => _openOrder(context, n),
          );
        },
      );
    });
  }

  Future<void> _openOrder(
    BuildContext context,
    Map<String, dynamic> notification,
  ) async {
    final orderId = _orderId(notification);
    Navigator.of(context).pop();
    if (orderId == null) {
      showError(Exception('This notification is not linked to an order.'));
      return;
    }

    try {
      final order = await Get.find<OrdersController>().findOrFetchOrder(
        orderId,
      );
      if (order == null) {
        showError(Exception('This order could not be found.'));
        return;
      }
      Get.to(() => OrderDetailsView(order: order));
    } catch (e) {
      showError(e);
    }
  }

  String? _orderId(Map<String, dynamic> notification) {
    final directId = notification['order_id'];
    if (directId is String && directId.isNotEmpty) return directId;

    for (final key in ['data', 'payload', 'metadata']) {
      final value = notification[key];
      if (value is Map) {
        final id = value['order_id'] ?? value['orderId'];
        if (id is String && id.isNotEmpty) return id;
      }
    }
    return null;
  }
}
