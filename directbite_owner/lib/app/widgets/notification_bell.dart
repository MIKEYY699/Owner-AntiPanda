import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../controllers/orders_controller.dart';
import '../core/app_text.dart';
import '../core/helpers.dart';
import '../modules/orders/order_details_view.dart';
import 'app_sheet_scaffold.dart';
import 'count_badge.dart';
import 'empty_state.dart';
import 'icon_action_button.dart';
import 'icon_tile.dart';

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

/// Bell button with the number of new notifications.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<NotificationService>();
    return Obx(() {
      final count = service.unread;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          IconActionButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            onTap: () {
              service.markAllRead();
              showSheet(const _NotificationsSheet());
            },
          ),
          if (count > 0)
            Positioned(top: -2, right: -2, child: CountBadge(count)),
        ],
      );
    });
  }
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context) {
    final service = Get.find<NotificationService>();
    return AppSheetScaffold(
      title: 'Notifications',
      onClose: () => Navigator.of(context).pop(),
      bodyPadding: const EdgeInsets.fromLTRB(0, 4, 0, 16),
      maxHeightFactor: 0.72,
      body: Obx(() {
        final items = service.items.toList();
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'You’re all caught up',
              message: 'New orders and news from DirectBite show up here.',
            ),
          );
        }
        return Column(
          children: [
            for (final (index, n) in items.indexed) ...[
              if (index > 0) const Divider(indent: 70, endIndent: 20),
              InkWell(
                onTap: () => _openOrder(context, n),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(
                        _orderId(n) == null
                            ? Icons.campaign_outlined
                            : Icons.receipt_long_outlined,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n['title'] as String, style: AppText.name),
                            Text(n['message'] as String, style: AppText.detail),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        dateTimeOf(DateTime.parse(n['created_at'] as String)),
                        style: AppText.detail,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      }),
    );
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
