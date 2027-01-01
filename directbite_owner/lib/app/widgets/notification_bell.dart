import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  /// Notifications already seen by this app. Null until the first ones load.
  Set<Object?>? _known;
  DateTime? _openedAt;

  /// A tapped alert that waits until the restaurant has loaded.
  Map<String, dynamic>? _waiting;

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
    _known = null;
    _waiting = null;
    if (userId == null) return;
    _rows = Supabase.instance.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(30)
        .listen(receive, onError: (e) => debugPrint('Notifications error: $e'));
  }

  /// The latest rows. Anything that was not there before is shown on screen:
  /// phones do not show an alert for the app that is open.
  void receive(List<Map<String, dynamic>> rows) {
    final known = _known;
    _known = {...?known, for (final row in rows) row['id']};
    items.assignAll(rows);
    if (known == null) return; // the first load is not news
    final fresh = rows
        .where((n) => n['is_read'] != true && !known.contains(n['id']))
        .firstOrNull;
    if (fresh != null) _announce(fresh);
  }

  void _announce(Map<String, dynamic> notification) {
    if (_isNewOrder(notification)) return;
    // Its alert was just tapped, so it has been seen.
    final opened = _openedAt;
    if (opened != null &&
        DateTime.now().difference(opened) < const Duration(seconds: 10)) {
      return;
    }
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    HapticFeedback.vibrate();
    showNews(
      notification['title'] as String? ?? 'DirectBite',
      notification['message'] as String? ?? '',
      onTap: () => _open(notification),
    );
  }

  /// A new order already rings and has its own message.
  bool _isNewOrder(Map<String, dynamic> notification) {
    final id = orderIdOf(notification);
    if (id == null || !Get.isRegistered<OrdersController>()) return false;
    final order = Get.find<OrdersController>().orders.firstWhereOrNull(
      (order) => order.id == id,
    );
    if (order == null) return true;
    final sent = DateTime.tryParse('${notification['created_at']}');
    return sent != null &&
        sent.difference(order.placedAt).abs() < const Duration(seconds: 10);
  }

  /// An alert outside the app was tapped.
  void openFromPhone(Map<String, dynamic> payload) {
    _openedAt = DateTime.now();
    _waiting = payload;
    openWaiting();
  }

  /// Home calls this too, for an alert that started the app.
  void openWaiting() {
    final payload = _waiting;
    if (payload == null || !Get.isRegistered<OrdersController>()) return;
    _waiting = null;
    _open(payload);
  }

  void _open(Map<String, dynamic> notification) {
    final id = orderIdOf(notification);
    if (id != null) {
      openOrder(id);
    } else {
      showSheet(const _NotificationsSheet()); // news without an order
    }
  }

  Future<void> openOrder(String id) async {
    try {
      final order = await Get.find<OrdersController>().findOrFetchOrder(id);
      if (order == null) throw Exception('This order could not be found.');
      Get.to(() => OrderDetailsView(order: order));
    } catch (e) {
      showError(e);
    }
  }

  static String? orderIdOf(Map<String, dynamic> notification) {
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
                // News without an order has nothing more to open.
                onTap: switch (NotificationService.orderIdOf(n)) {
                  null => null,
                  final id => () {
                    Navigator.of(context).pop();
                    service.openOrder(id);
                  },
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(
                        NotificationService.orderIdOf(n) == null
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
}
