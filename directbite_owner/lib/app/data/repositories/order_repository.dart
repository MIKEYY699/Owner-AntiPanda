import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order_models.dart';

class OrderRepository {
  SupabaseClient get _db => Supabase.instance.client;

  /// Latest 100 orders of this restaurant, each with its dishes.
  Future<List<OrderModel>> fetch(String restaurantId) async {
    final rows = await _db
        .from('orders')
        .select('*, order_items(*)')
        .eq('restaurant_id', restaurantId)
        .order('placed_at', ascending: false)
        .limit(100);
    return rows.map((r) => OrderModel.fromMap(r)).toList();
  }

  Future<OrderModel?> fetchById(String restaurantId, String orderId) async {
    final row = await _db
        .from('orders')
        .select('*, order_items(*)')
        .eq('restaurant_id', restaurantId)
        .eq('id', orderId)
        .maybeSingle();
    return row == null ? null : OrderModel.fromMap(row);
  }

  /// Changes the status only if the order is still in [from]; the customer or
  /// DirectBite may have cancelled it in the meantime.
  Future<void> updateStatus(
    String orderId,
    String status, {
    required String from,
  }) async {
    final rows = await _db
        .from('orders')
        .update({'status': status})
        .eq('id', orderId)
        .eq('status', from)
        .select('id');
    if (rows.isEmpty) {
      throw Exception(
        'This order has already changed, for example because the customer cancelled it. The list has been refreshed.',
      );
    }
  }

  /// Live updates: calls [onChange] whenever an order or its dishes change,
  /// and [onNewOrder] when a brand-new order arrives.
  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onNewOrder,
    required void Function() onChange,
  }) {
    final filter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'restaurant_id',
      value: restaurantId,
    );
    return _db
        .channel('owner-orders-$restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'orders',
          filter: filter,
          callback: (payload) {
            onNewOrder();
            onChange();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: filter,
          callback: (payload) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'order_items',
          callback: (payload) => onChange(),
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _db.removeChannel(channel);
  }
}
