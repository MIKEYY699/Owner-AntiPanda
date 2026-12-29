import 'package:directbite_owner/app/controllers/menu_manager_controller.dart';
import 'package:directbite_owner/app/controllers/orders_controller.dart';
import 'package:directbite_owner/app/controllers/restaurant_controller.dart';
import 'package:directbite_owner/app/data/models/menu_models.dart';
import 'package:directbite_owner/app/data/models/order_models.dart';
import 'package:directbite_owner/app/data/models/restaurant_model.dart';
import 'package:directbite_owner/app/data/repositories/menu_repository.dart';
import 'package:directbite_owner/app/data/repositories/order_repository.dart';
import 'package:directbite_owner/app/data/repositories/restaurant_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _order(String id, {String status = 'confirmed'}) => {
  'id': id,
  'reference': 'DB-$id',
  'status': status,
  'total': 100,
  'placed_at': '2026-12-0${id}T10:00:00Z',
  'delivery_address': 'House 1',
};

class _FakeOrders extends OrderRepository {
  final rows = {
    for (final id in ['1', '2']) id: _order(id),
  };
  final requests = <String>[];
  late void Function(String?, [Map<String, dynamic>?]) live;

  @override
  Future<List<OrderModel>> fetch(String restaurantId) async {
    requests.add('all');
    return rows.values.map(OrderModel.fromMap).toList();
  }

  @override
  Future<List<OrderModel>> fetchByIds(String rid, Iterable<String> ids) async {
    requests.add(ids.join(','));
    return [for (final id in ids) OrderModel.fromMap(rows[id]!)];
  }

  @override
  Future<void> updateStatus(
    String orderId,
    String status, {
    required String from,
  }) async => rows[orderId]!['status'] = status;

  @override
  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onNewOrder,
    required void Function(String? orderId, [Map<String, dynamic>? updated])
    onChange,
  }) {
    live = onChange;
    return RealtimeClient('ws://localhost').channel('test');
  }

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {}
}

class _FakeMenu extends MenuRepository {
  int loads = 0;
  late void Function() live;
  final row = <String, dynamic>{
    'id': 'd1',
    'restaurant_id': 'r1',
    'category_id': 'c1',
    'name': 'Karahi',
    'price': 900,
    'stock': 'in',
  };

  @override
  Future<List<MenuCategoryModel>> fetchCategories(String restaurantId) async =>
      [];

  @override
  Future<List<MenuItemModel>> fetchItems(String restaurantId) async {
    loads++;
    return [MenuItemModel.fromMap(row)];
  }

  @override
  Future<MenuItemModel> updateItem(String id, Map<String, dynamic> data) async {
    row.addAll(data);
    return MenuItemModel.fromMap(row);
  }

  @override
  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onChange,
  }) {
    live = onChange;
    return RealtimeClient('ws://localhost').channel('test');
  }

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {}
}

RestaurantController _restaurant() =>
    RestaurantController(RestaurantRepository())
      ..restaurant.value = RestaurantModel.fromMap({
        'id': 'r1',
        'name': 'Test Grill',
        'slug': 'test-grill',
      });

void main() {
  testWidgets('only orders that changed are loaded again', (tester) async {
    final repo = _FakeOrders();
    final orders = OrdersController(repo, _restaurant());
    orders.onReady();
    await tester.pump();
    expect(repo.requests, ['all']);

    // This phone's own change comes back as a live update.
    await orders.changeStatus(orders.orders.first, 'preparing');
    repo.live('1', {...repo.rows['1']!});
    await tester.pump(const Duration(seconds: 1));
    expect(repo.requests, ['all']);

    // The customer cancels, and a new order arrives with its dishes.
    repo.rows['2']!['status'] = 'cancelled';
    repo.live('2', {...repo.rows['2']!});
    repo.rows['3'] = _order('3');
    repo.live('3');
    repo.live('3');
    await tester.pump(const Duration(seconds: 1));
    expect(repo.requests, ['all', '2,3']);
    expect(orders.orders.map((order) => '${order.id} ${order.status}'), [
      '3 confirmed',
      '2 cancelled',
      '1 preparing',
    ]);
    orders.onClose();
  });

  testWidgets('saving a dish shows it at once and reloads once', (
    tester,
  ) async {
    final repo = _FakeMenu();
    final menu = MenuManagerController(repo, _restaurant());
    menu.onReady();
    await tester.pump();
    expect(repo.loads, 1);

    await menu.toggleSoldOut(menu.items.single);
    expect(menu.items.single.soldOut, isTrue);
    repo.live();
    await tester.pump(const Duration(seconds: 1));
    expect(repo.loads, 2);
    menu.onClose();
  });
}
