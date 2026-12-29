import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/helpers.dart';
import '../data/models/order_models.dart';
import '../data/repositories/order_repository.dart';
import 'restaurant_controller.dart';

typedef DaySales = ({DateTime day, int sales, int orders});

class OrdersController extends GetxController {
  static const _orderAlertChannel = MethodChannel(
    'com.example.directbite_owner/order_alert',
  );

  OrdersController(this._repo, this._restaurant);

  final OrderRepository _repo;
  final RestaurantController _restaurant;

  final orders = <OrderModel>[].obs;
  final isLoading = true.obs;

  RealtimeChannel? _channel;
  Timer? _debounce;
  final Set<String> _changed = {};
  AppLifecycleListener? _lifecycle;
  Timer? _iosRingtoneRepeat;
  bool _isRinging = false;

  String get _rid => _restaurant.id ?? '';

  @override
  void onReady() {
    super.onReady();
    load();
    _listen();
    // Live updates pause while the app is in the background, so catch up on return.
    _lifecycle = AppLifecycleListener(onResume: () => load(silent: true));
  }

  @override
  void onClose() {
    _debounce?.cancel();
    _lifecycle?.dispose();
    _iosRingtoneRepeat?.cancel();
    if (_isRinging) {
      _isRinging = false;
      unawaited(
        _stopRingtone().catchError(
          (Object e) => debugPrint('Could not stop order ringtone: $e'),
        ),
      );
    }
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
      await _syncOrderRingtone();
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
      onNewOrder: () => showInfo('A new order just came in.'),
      onChange: _onOrderChange,
    );
  }

  void _onOrderChange(String? orderId, [Map<String, dynamic>? updated]) {
    if (orderId == null) return;
    if (updated != null) {
      final i = orders.indexWhere((order) => order.id == orderId);
      // Usually this phone's own change coming back.
      if (i != -1 && orders[i].matches(updated)) return;
    }
    _changed.add(orderId);
    // Wait a moment so the order and its dishes are both saved.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), _loadChanged);
  }

  Future<void> _loadChanged() async {
    final ids = {..._changed};
    _changed.clear();
    if (_rid.isEmpty || ids.isEmpty) return;
    try {
      final fresh = await _repo.fetchByIds(_rid, ids);
      final freshIds = fresh.map((order) => order.id).toSet();
      final all = [
        ...orders.where((order) => !freshIds.contains(order.id)),
        ...fresh,
      ]..sort((a, b) => b.placedAt.compareTo(a.placedAt));
      orders.assignAll(all.take(OrderRepository.fetchLimit));
      await _syncOrderRingtone();
    } catch (_) {
      await load(silent: true); // also shows the problem
    }
  }

  List<OrderModel> withStatus(List<String> statuses) =>
      orders.where((o) => statuses.contains(o.status)).toList();

  int get newCount =>
      orders.where((o) => o.status == OrderStatus.placed).length;

  /// The last seven days, today last. Cancelled orders do not count.
  ///
  /// Only the latest [OrderRepository.fetchLimit] orders are on the phone, so
  /// days that may be missing some are left out instead of shown too low.
  List<DaySales> get weekSales {
    final now = DateTime.now();
    final oldest = orders.length < OrderRepository.fetchLimit || orders.isEmpty
        ? null
        : orders.last.placedAt.toLocal();
    final days = <DaySales>[];
    for (var back = 6; back >= 0; back--) {
      final day = DateTime(now.year, now.month, now.day - back);
      if (back > 0 && oldest != null && oldest.isAfter(day)) continue;
      var sales = 0, count = 0;
      for (final order in orders) {
        final placed = order.placedAt.toLocal();
        if (order.status == OrderStatus.cancelled ||
            placed.year != day.year ||
            placed.month != day.month ||
            placed.day != day.day) {
          continue;
        }
        sales += order.total;
        count++;
      }
      days.add((day: day, sales: sales, orders: count));
    }
    return days;
  }

  Future<void> changeStatus(OrderModel order, String status) async {
    try {
      await _repo.updateStatus(order.id, status, from: order.status);
      final i = orders.indexWhere((o) => o.id == order.id);
      if (i != -1) orders[i] = orders[i].copyWith(status: status);
      await _syncOrderRingtone();
    } catch (e) {
      showError(e);
      await load(silent: true);
    }
  }

  Future<OrderModel?> findOrFetchOrder(String orderId) async {
    final existingIndex = orders.indexWhere((order) => order.id == orderId);
    if (existingIndex != -1) return orders[existingIndex];
    if (_rid.isEmpty) return null;

    final order = await _repo.fetchById(_rid, orderId);
    if (order != null) {
      orders.insert(0, order);
      await _syncOrderRingtone();
    }
    return order;
  }

  Future<void> _syncOrderRingtone() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    final shouldRing = newCount > 0;
    if (shouldRing == _isRinging) return;
    _isRinging = shouldRing;

    try {
      if (shouldRing) {
        await _playRingtone();
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          _iosRingtoneRepeat = Timer.periodic(
            const Duration(seconds: 4),
            (_) => unawaited(_playRingtone().catchError(_handleRingtoneError)),
          );
        }
      } else {
        _iosRingtoneRepeat?.cancel();
        _iosRingtoneRepeat = null;
        await _stopRingtone();
      }
    } catch (e) {
      _handleRingtoneError(e);
    }
  }

  void _handleRingtoneError(Object error) {
    _isRinging = false;
    _iosRingtoneRepeat?.cancel();
    _iosRingtoneRepeat = null;
    showError(error);
  }

  Future<void> _playRingtone() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _orderAlertChannel.invokeMethod<void>('start');
    } else {
      await SystemSound.play(SystemSoundType.alert);
    }
  }

  Future<void> _stopRingtone() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _orderAlertChannel.invokeMethod<void>('stop');
    }
  }
}
