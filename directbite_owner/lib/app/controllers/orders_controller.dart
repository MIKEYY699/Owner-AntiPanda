import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/helpers.dart';
import '../data/models/order_models.dart';
import '../data/repositories/order_repository.dart';
import 'restaurant_controller.dart';

class OrdersController extends GetxController {
  OrdersController(this._repo, this._restaurant);

  final OrderRepository _repo;
  final RestaurantController _restaurant;

  final orders = <OrderModel>[].obs;
  final isLoading = true.obs;

  RealtimeChannel? _channel;
  Timer? _debounce;

  String get _rid => _restaurant.id ?? '';

  @override
  void onReady() {
    super.onReady();
    load();
    _listen();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    final channel = _channel;
    if (channel != null) _repo.unsubscribe(channel);
    super.onClose();
  }

  Future<void> load({bool silent = false}) async {
    if (_rid.isEmpty) {
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    try {
      orders.assignAll(await _repo.fetch(_rid));
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  void _listen() {
    if (_rid.isEmpty) return;
    _channel = _repo.subscribe(
      _rid,
      onNewOrder: () => Get.snackbar('New order', 'A new order just came in.'),
      onChange: _scheduleReload,
    );
  }

  // Wait a moment so the order and its dishes are both saved before we reload.
  void _scheduleReload() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => load(silent: true));
  }

  List<OrderModel> withStatus(List<String> statuses) =>
      orders.where((o) => statuses.contains(o.status)).toList();

  int get newCount => orders.where((o) => o.status == OrderStatus.placed).length;

  List<OrderModel> get todayOrders {
    final now = DateTime.now();
    return orders.where((o) {
      final d = o.placedAt.toLocal();
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();
  }

  int get todayRevenue => todayOrders
      .where((o) => o.status != OrderStatus.cancelled)
      .fold(0, (sum, o) => sum + o.total);

  Future<void> changeStatus(OrderModel order, String status) async {
    try {
      await _repo.updateStatus(order.id, status);
      final i = orders.indexWhere((o) => o.id == order.id);
      if (i != -1) orders[i] = orders[i].copyWith(status: status);
    } catch (e) {
      showError(e);
    }
  }
}
