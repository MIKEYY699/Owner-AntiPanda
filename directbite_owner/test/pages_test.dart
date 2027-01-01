import 'package:directbite_owner/app/widgets/map_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:directbite_owner/app/controllers/menu_manager_controller.dart';
import 'package:directbite_owner/app/controllers/offers_controller.dart';
import 'package:directbite_owner/app/controllers/orders_controller.dart';
import 'package:directbite_owner/app/controllers/restaurant_controller.dart';
import 'package:directbite_owner/app/data/models/menu_models.dart';
import 'package:directbite_owner/app/data/models/offer_models.dart';
import 'package:directbite_owner/app/data/models/order_models.dart';
import 'package:directbite_owner/app/data/models/restaurant_model.dart';
import 'package:directbite_owner/app/data/repositories/menu_repository.dart';
import 'package:directbite_owner/app/data/repositories/offer_repository.dart';
import 'package:directbite_owner/app/data/repositories/order_repository.dart';
import 'package:directbite_owner/app/data/repositories/restaurant_repository.dart';
import 'package:directbite_owner/app/modules/menu/categories_sheet.dart';
import 'package:directbite_owner/app/modules/menu/menu_item_form_view.dart';
import 'package:directbite_owner/app/modules/offers/offer_form_view.dart';
import 'package:directbite_owner/app/modules/orders/order_details_view.dart';
import 'package:directbite_owner/app/modules/restaurant/restaurant_form_view.dart';
import 'package:directbite_owner/app/core/helpers.dart';
import 'package:directbite_owner/app/routes/app_routes.dart';
import 'package:directbite_owner/app/services/appearance_service.dart';
import 'package:directbite_owner/app/widgets/notification_bell.dart';
import 'package:directbite_owner/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Saves a picture of every page when run with --dart-define=SHOTS=folder.
const _shots = String.fromEnvironment('SHOTS');

RealtimeChannel _channel() => RealtimeClient('ws://localhost').channel('test');

final _restaurant = <String, dynamic>{
  'id': 'r1',
  'name': 'Haveli Karahi Point',
  'slug': 'haveli',
  'cuisines': ['Desi', 'BBQ & Grill'],
  'eta_min': 25,
  'eta_max': 40,
  'delivery_fee': 99,
  'min_order': 500,
  'status': 'open',
  'image': 'https://example.com/a.jpg',
  'zones': ['Qila Didar Singh'],
  'lat': 32.135,
  'lng': 74.012,
  'closes_at': '11:30 PM',
  'opens_at': '11:00 AM',
  'platform_status': 'active',
};

class _Restaurants extends RestaurantRepository {
  final updates = <Map<String, dynamic>>[];

  @override
  Future<RestaurantModel> update(String id, Map<String, dynamic> data) async {
    updates.add(data);
    return RestaurantModel.fromMap({..._restaurant, ...data});
  }
}

/// Setup needs a signed-in user to save, so this stops just before that.
class _SetupController extends RestaurantController {
  _SetupController() : super(Get.find<RestaurantRepository>());

  Map<String, dynamic>? created;

  @override
  Future<bool> saveRestaurant(
    Map<String, dynamic> data, {
    required bool isNew,
  }) async {
    if (!isNew) return super.saveRestaurant(data, isNew: false);
    created = data;
    return false;
  }
}

class _Orders extends OrderRepository {
  final changes = <String>[];

  static Map<String, dynamic> _row(int i, String status) => {
    'id': 'o$i',
    'reference': 'DB-10$i',
    'status': status,
    'subtotal': 1850,
    'discount': 185,
    'delivery_fee': 99,
    'tax': 296,
    'service_fee': 35,
    'total': 2095,
    'coupon_code': 'SAVE10',
    'payment_method': 'Cash on delivery',
    'delivery_address': 'House 12, Street 4, Block B, Qila Didar Singh',
    'delivery_lat': 32.13,
    'delivery_lng': 74.01,
    'placed_at': DateTime.now()
        .subtract(Duration(minutes: i == 9 ? 6000 : i))
        .toIso8601String(),
    'customer_name': i == 4 ? null : 'Ayesha Khan $i',
    'customer_phone': '0300 1234567',
    'order_items': [
      {
        'name': 'Chicken Karahi',
        'quantity': 2,
        'modifiers': ['Large', 'Extra spicy'],
        'instructions': 'No coriander please',
        'line_total': 1700,
      },
      {'name': 'Roghni Naan', 'quantity': 3, 'line_total': 150},
    ],
  };

  @override
  Future<List<OrderModel>> fetch(String restaurantId) async => [
    _row(1, 'placed'),
    _row(2, 'confirmed'),
    _row(3, 'on_the_way'),
    _row(4, 'delivered'),
    _row(5, 'cancelled'),
    _row(9, 'delivered'),
  ].map(OrderModel.fromMap).toList();

  @override
  Future<void> updateStatus(
    String orderId,
    String status, {
    required String from,
  }) async => changes.add('$orderId $from>$status');

  @override
  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onNewOrder,
    required void Function(String? orderId, [Map<String, dynamic>? updated])
    onChange,
  }) => _channel();

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {}
}

class _Menu extends MenuRepository {
  final added = <Map<String, dynamic>>[];
  final categories = ['Mains', 'Drinks'];

  @override
  Future<MenuCategoryModel> addCategory(Map<String, dynamic> data) async {
    categories.add(data['label'] as String);
    return MenuCategoryModel.fromMap({...data, 'id': 'c${categories.length}'});
  }

  static Map<String, dynamic> _dish(
    int i,
    String category,
    String name, {
    String stock = 'in',
  }) => {
    'id': 'd$i',
    'restaurant_id': 'r1',
    'category_id': category,
    'name': name,
    'description': 'Cooked fresh in a cast-iron pan',
    'price': 900 + i,
    'promo_price': i == 2 ? 750 : null,
    'stock': stock,
    'popular': i == 1,
    'sizes': i == 1
        ? [
            {'name': 'Half', 'price': 900},
            {'name': 'Full', 'price': 1700},
          ]
        : null,
  };

  final dishes = {
    'd1': _dish(1, 'c1', 'Chicken Karahi'),
    'd2': _dish(2, 'c1', 'Mutton Karahi with a rather long name on it'),
    'd3': _dish(3, 'c1', 'Daal Makhni', stock: 'out'),
    'd4': _dish(4, 'c2', 'Mint Lemonade', stock: 'low'),
  };

  @override
  Future<List<MenuCategoryModel>> fetchCategories(String restaurantId) async =>
      [
        for (final (i, label) in categories.indexed)
          MenuCategoryModel(
            id: 'c${i + 1}',
            restaurantId: 'r1',
            label: label,
            sortOrder: i,
          ),
      ];

  @override
  Future<List<MenuItemModel>> fetchItems(String restaurantId) async =>
      dishes.values.map(MenuItemModel.fromMap).toList();

  @override
  Future<MenuItemModel> addItem(Map<String, dynamic> data) async {
    added.add(data);
    final row = {...data, 'id': 'new${added.length}'};
    dishes[row['id'] as String] = row;
    return MenuItemModel.fromMap(row);
  }

  @override
  Future<MenuItemModel> updateItem(String id, Map<String, dynamic> data) async {
    dishes[id]!.addAll(data);
    return MenuItemModel.fromMap(dishes[id]!);
  }

  @override
  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onChange,
  }) => _channel();

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {}
}

class _Offers extends OfferRepository {
  final saved = <Map<String, dynamic>>[];

  @override
  Future<List<OfferModel>> fetchOffers(String restaurantId) async => [
    OfferModel.fromMap({
      'id': 'x1',
      'title': '10% off every karahi',
      'description': 'On all karahi dishes, delivery only',
      'code': 'SAVE10',
      'expires_in': 'Ends Sunday',
      'tone': 'accent',
    }),
    OfferModel.fromMap({
      'id': 'x2',
      'title': 'Free naan with every order',
      'is_active': false,
    }),
  ];

  @override
  Future<List<CouponModel>> fetchCoupons(String restaurantId) async => [
    CouponModel.fromMap({
      'code': 'SAVE10',
      'kind': 'percent',
      'value': 10,
      'max_discount': 250,
      'min_spend': 1000,
    }),
  ];

  @override
  Future<OfferModel> updateOffer(String id, Map<String, dynamic> data) async {
    saved.add(data);
    return OfferModel.fromMap({...data, 'id': id});
  }

  @override
  Future<CouponModel> updateCoupon(
    String code,
    Map<String, dynamic> data,
  ) async => CouponModel.fromMap({...data, 'code': code});

  @override
  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onChange,
  }) => _channel();

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {}
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> open(WidgetTester tester, String route) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  if (tester.view.physicalSize.width > 1000) {
    tester.view.physicalSize = const Size(400, 860);
  }
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    for (final font in ['PlusJakartaSans', 'FlutterTest']) {
      final loader = FontLoader(font)
        ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'));
      await loader.load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    Get.put(
      AppearanceService(await SharedPreferences.getInstance()),
      permanent: true,
    );
  });
  Get.put<RestaurantRepository>(_Restaurants(), permanent: true);
  Get.put<OrderRepository>(_Orders(), permanent: true);
  Get.put<MenuRepository>(_Menu(), permanent: true);
  Get.put<OfferRepository>(_Offers(), permanent: true);
  Get.put<RestaurantController>(_SetupController(), permanent: true);
  await tester.pumpWidget(const OwnerApp());
  await settle(tester);
  if (route != Routes.login) {
    if (route == Routes.home) {
      Get.find<RestaurantController>().restaurant.value =
          RestaurantModel.fromMap(_restaurant);
    }
    Get.offAllNamed<void>(route);
    await settle(tester);
  }
}

Future<void> messageGone(WidgetTester tester) async {
  for (var i = 0; i < 28; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> close(WidgetTester tester) async {
  await messageGone(tester);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
  Get.reset();
}

/// Marks a place on the map page that [MapField] opens.
Future<void> mark(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Mark on the map'));
  await tester.tap(find.text('Mark on the map'));
  await settle(tester);
  await tester.tap(find.text('Use my location'));
  await settle(tester);
  await tester.tap(find.text('Use this place'));
  await settle(tester);
}

Future<void> tab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await settle(tester);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    MapPicker.showStreets = false;
    MapPicker.locate = () async => const LatLng(32.135, 74.012);
    SharedPreferences.setMockInitialValues({});
    // The order ringtone, which only exists on a phone.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.example.directbite_owner/order_alert'),
          (_) async => null,
        );
    await Supabase.initialize(
      url: 'http://localhost',
      anonKey: 'test',
      debug: false,
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  testWidgets('setup asks five things in turn and keeps the answers', (
    tester,
  ) async {
    await open(tester, Routes.onboarding);
    final controller = Get.find<RestaurantController>() as _SetupController;

    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Enter the restaurant name'), findsOneWidget);
    expect(find.text('Choose at least one cuisine'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Chai Khana');
    await tester.tap(find.text('Desi'));
    await tester.tap(find.text('Continue'));
    await settle(tester);

    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Mark the place on the map.'), findsOneWidget);
    await mark(tester);
    expect(find.text('Marked on the map'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await settle(tester);

    await tester.enterText(find.byType(TextFormField).at(3), '10');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Must be at least 25'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(3), '45');

    // The phone's own back button goes one step back.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Marked on the map'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('45'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await settle(tester);

    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Enter your GST, or 0 for none'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '160');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Must be 30 or less'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '5');
    await settle(tester);
    expect(find.textContaining('pays Rs 50 GST'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await settle(tester);

    await tester.tap(find.text('Create restaurant'));
    await settle(tester);
    expect(controller.created, isNull);
    expect(find.text('Pick a closing time'), findsOneWidget);
    await tester.tap(find.text('Closes'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.text('Create restaurant'));
    await settle(tester);
    expect(controller.created!.remove('lat'), closeTo(32.135, 0.0001));
    expect(controller.created!.remove('lng'), closeTo(74.012, 0.0001));
    expect(controller.created, {
      'name': 'Chai Khana',
      'alt': 'Chai Khana',
      'cuisines': ['Desi'],
      'price_tier': 2,
      'zones': ['Qila Didar Singh'],
      'delivery_fee': 99,
      'min_order': 500,
      'eta_min': 25,
      'eta_max': 45,
      'tax_percent': 5,
      'opens_at': null,
      'closes_at': '11:00 PM',
      'image': '',
      'offer': null,
    });
    await close(tester);
  });

  testWidgets('a section saves only its own details, then closes', (
    tester,
  ) async {
    await open(tester, Routes.home);
    await tab(tester, 'Account');
    await tester.tap(find.text('Delivery'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).at(0), '120');
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    expect(find.byType(RestaurantFormView), findsNothing);
    expect((Get.find<RestaurantRepository>() as _Restaurants).updates.single, {
      'delivery_fee': 120,
      'min_order': 500,
      'eta_min': 25,
      'eta_max': 40,
    });
    await close(tester);
  });

  testWidgets('a new order is accepted once, and rejected after asking', (
    tester,
  ) async {
    await open(tester, Routes.home);
    final changes = (Get.find<OrderRepository>() as _Orders).changes;
    await tester.tap(find.text('Accept'));
    await tester.tap(find.text('Accept'), warnIfMissed: false);
    await settle(tester);
    expect(changes, ['o1 placed>confirmed']);

    final orders = Get.find<OrdersController>().orders;
    orders[0] = orders[0].copyWith(status: 'placed');
    await settle(tester);
    await tester.tap(find.text('Reject'));
    await settle(tester);
    await tester.tap(find.text('Keep order'));
    await settle(tester);
    expect(changes, hasLength(1));
    await tester.tap(find.text('Reject'));
    await settle(tester);
    await tester.tap(find.text('Cancel order'));
    await settle(tester);
    expect(changes.last, 'o1 placed>cancelled');
    await close(tester);
  });

  testWidgets('dishes: add several, check hidden fields, sold out', (
    tester,
  ) async {
    await open(tester, Routes.home);
    await tab(tester, 'Menu');
    final repo = Get.find<MenuRepository>() as _Menu;

    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    expect(repo.dishes['d1']!['stock'], 'out');

    await tester.tap(find.text('Add dish'));
    await settle(tester);
    // The name is out of view by then, and is still checked.
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -2000),
    );
    await settle(tester);
    await tester.tap(find.text('Save and add another'));
    await settle(tester);
    expect(find.text('Enter the dish name').hitTestable(), findsOneWidget);
    expect(repo.added, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Seekh Kebab');
    await tester.enterText(fields.at(2), '450');
    await tester.tap(find.text('Save and add another'));
    await settle(tester);
    expect(find.byType(MenuItemFormView), findsOneWidget);
    await tester.enterText(fields.at(0), 'Raita');
    await tester.enterText(fields.at(2), '80');
    await tester.tap(find.text('Add dish').last);
    await settle(tester);
    expect(find.byType(MenuItemFormView), findsNothing);
    expect(repo.added.map((dish) => dish['name']), ['Seekh Kebab', 'Raita']);
    await close(tester);
  });

  testWidgets('a deal keeps its code and limits when edited', (tester) async {
    await open(tester, Routes.home);
    await tab(tester, 'Deals');
    await tester.tap(find.text('10% off every karahi'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '10% off');
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    expect(find.byType(OfferFormView), findsNothing);
    final saved = (Get.find<OfferRepository>() as _Offers).saved.single;
    expect(saved['title'], '10% off');
    expect(saved['code'], 'SAVE10');
    expect(saved['min_spend'], 1000);
    expect(saved['tone'], 'accent');
    await close(tester);
  });

  testWidgets('an empty menu starts with a few taps', (tester) async {
    await open(tester, Routes.home);
    final repo = Get.find<MenuRepository>() as _Menu;
    repo
      ..categories.clear()
      ..dishes.clear();
    await Get.find<MenuManagerController>().load();
    await tab(tester, 'Menu');
    await tester.tap(find.text('Drinks'));
    await tester.tap(find.text('Mains'));
    await tester.pump();
    await tester.tap(find.text('Add 2 categories'));
    await settle(tester);
    expect(repo.categories, ['Mains', 'Drinks']);

    // A dish started from a category goes into that category.
    await tester.tap(find.text('Add a dish to Drinks'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Lassi');
    await tester.enterText(find.byType(TextFormField).at(2), '150');
    await tester.tap(find.text('Add dish').last);
    await settle(tester);
    expect(repo.added.single['category_id'], 'c2');
    await close(tester);
  });

  testWidgets('notifications show in the open app and lead to the order', (
    tester,
  ) async {
    await open(tester, Routes.home);
    final service = Get.find<NotificationService>();
    final order = Get.find<OrdersController>().orders.first;
    Map<String, dynamic> row(String id, String title, {bool isNew = false}) => {
      'id': id,
      'title': title,
      'message': 'Details of $title',
      'is_read': false,
      'order_id': title == 'Approved' ? null : order.id,
      'created_at': order.placedAt
          .add(isNew ? Duration.zero : const Duration(minutes: 9))
          .toIso8601String(),
    };

    // What was there at the start is not news, and a new order already rings.
    service.receive([row('1', 'Old')]);
    service.receive([row('2', 'New order', isNew: true), row('1', 'Old')]);
    await settle(tester);
    expect(find.textContaining('Details of'), findsNothing);
    expect(service.unread, 2);

    service.receive([row('3', 'Order cancelled'), ...service.items]);
    await settle(tester);
    expect(find.textContaining('Details of Order cancelled'), findsOneWidget);
    await tester.tap(find.text('View'));
    await settle(tester);
    expect(find.byType(OrderDetailsView), findsOneWidget);
    Get.key.currentState!.pop();
    await settle(tester);

    // News without an order opens the list, where it is only text.
    service.receive([row('4', 'Approved'), ...service.items]);
    await settle(tester);
    await tester.tap(find.text('View'));
    await settle(tester);
    expect(find.text('Notifications'), findsOneWidget);
    await tester.tap(find.text('Approved'));
    await settle(tester);
    expect(find.text('Notifications'), findsOneWidget);
    Get.key.currentState!.pop();
    await settle(tester);

    // An alert tapped outside the app, also when Home has not opened yet.
    final orders = Get.find<OrdersController>();
    Get.delete<OrdersController>(force: true);
    service.openFromPhone({'order_id': order.id});
    await settle(tester);
    expect(find.byType(OrderDetailsView), findsNothing);
    Get.put(orders);
    service.openWaiting();
    await settle(tester);
    expect(find.byType(OrderDetailsView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('the sold out filter shows only those dishes', (tester) async {
    await open(tester, Routes.home);
    await tab(tester, 'Menu');
    await tester.tap(find.text('Sold out').first);
    await settle(tester);
    expect(find.text('Daal Makhni'), findsOneWidget);
    expect(find.text('Chicken Karahi'), findsNothing);
    // Back in stock: nothing is sold out, so everything shows again.
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.text('Chicken Karahi'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a deal idea fills in the form and saves nothing', (
    tester,
  ) async {
    await open(tester, Routes.home);
    Get.find<OffersController>().offers.clear();
    await tab(tester, 'Deals');
    await tester.tap(find.text('10% off your order'));
    await settle(tester);
    expect(find.byType(OfferFormView), findsOneWidget);
    // In the field, and on the preview.
    expect(find.text('HAVELIKA10'), findsNWidgets(2));
    await tester.enterText(find.byType(TextFormField).first, '15% off');
    await tester.pump();
    expect(find.text('15% off'), findsNWidgets(2));
    expect((Get.find<OfferRepository>() as _Offers).saved, isEmpty);
    await close(tester);
  });

  testWidgets('sales leave out cancelled orders and unknown days', (
    tester,
  ) async {
    await open(tester, Routes.home);
    final controller = Get.find<OrdersController>();
    final sample = controller.orders.first;
    final now = DateTime.now();
    OrderModel order(
      int daysAgo, {
      String status = 'delivered',
      String id = '',
    }) => OrderModel.fromMap({
      ..._Orders._row(1, status),
      'id': '$daysAgo$status$id',
      'placed_at': DateTime(
        now.year,
        now.month,
        now.day - daysAgo,
        0,
        1,
      ).toIso8601String(),
    });

    controller.orders.assignAll([
      order(0),
      order(0, status: 'cancelled'),
      order(2),
      order(9),
    ]);
    final week = controller.weekSales;
    expect(week.map((day) => day.orders), [0, 0, 0, 0, 1, 0, 1]);
    expect(week.last.sales, sample.total);
    await settle(tester);
    await tester.tap(find.text(DateFormat('E').format(week[4].day)));
    await settle(tester);
    expect(find.textContaining('Sales on '), findsOneWidget);

    // With a full page of orders, older ones may exist that are not here.
    controller.orders.assignAll([
      for (var i = 0; i < OrderRepository.fetchLimit; i++)
        order(i < 60 ? 0 : 2, id: '-$i'),
    ]);
    expect(controller.weekSales, hasLength(2));
    await close(tester);
  });

  testWidgets('dark mode: the button, the setting and an open sheet', (
    tester,
  ) async {
    await open(tester, Routes.home);
    final appearance = Get.find<AppearanceService>();
    await tester.tap(find.byTooltip('Turn dark mode on'));
    await settle(tester);
    expect(appearance.mode.value, ThemeMode.dark);
    expect(find.byTooltip('Turn dark mode off'), findsOneWidget);

    await tab(tester, 'Account');
    await tester.scrollUntilVisible(find.text('Off'), 100);
    await tester.tap(find.text('Off'));
    await settle(tester);
    expect(appearance.isDark.value, isFalse);

    showSheet(const CategoriesSheet());
    await settle(tester);
    appearance.setMode(ThemeMode.dark);
    await settle(tester);
    final title = tester.renderObject<RenderParagraph>(find.text('Categories'));
    expect(title.text.style!.color!.computeLuminance(), greaterThan(0.5));
    await close(tester);
  });

  testWidgets('the steps on Home open the next thing to do', (tester) async {
    await open(tester, Routes.home);
    final rc = Get.find<RestaurantController>();
    final menu = Get.find<MenuManagerController>();
    Get.find<OrdersController>().orders.clear();
    menu.items.clear();
    void show(Map<String, dynamic> changes) => rc.restaurant.value =
        RestaurantModel.fromMap({..._restaurant, ...changes});

    show({'image': '', 'lat': null, 'platform_status': 'pending'});
    await settle(tester);
    expect(find.text('1/5'), findsOneWidget);
    await tester.tap(find.text('Open the map'));
    await settle(tester);
    expect(find.byType(RestaurantFormView), findsOneWidget);
    await mark(tester);
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    expect(rc.restaurant.value!.place, isNotNull);
    await messageGone(tester);

    show({'image': '', 'platform_status': 'pending'});
    await settle(tester);
    expect(find.text('2/5'), findsOneWidget);
    expect(find.text('Closed'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Add a photo'));
    await settle(tester);
    expect(find.byType(RestaurantFormView), findsOneWidget);
    Get.key.currentState!.pop();
    await settle(tester);

    show({'platform_status': 'pending'});
    await settle(tester);
    expect(find.text('3/5'), findsOneWidget);
    await tester.tap(find.text('Go to your menu'));
    await settle(tester);
    expect(find.text('Add dish').hitTestable(), findsOneWidget);
    await tab(tester, 'Home');

    // All done: the steps go away, and the restaurant can open and close.
    await menu.load();
    show({});
    await settle(tester);
    expect(find.textContaining('/5'), findsNothing);
    expect(find.text('Closed'), findsOneWidget);
    await close(tester);
  });

  // An overflow on any page fails the test.
  for (final (name, size, scale, mode) in [
    ('light', const Size(400, 860), 1.0, ThemeMode.light),
    ('dark', const Size(400, 860), 1.0, ThemeMode.dark),
    ('small phone, large text', const Size(320, 568), 1.6, ThemeMode.light),
  ]) {
    testWidgets('every page fits: $name', (tester) async {
      tester.view.physicalSize = _shots.isEmpty || scale > 1
          ? size
          : const Size(400, 1000);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      var number = 0;
      Future<void> look(String page) async {
        await settle(tester);
        if (_shots.isEmpty) return;
        await expectLater(
          find.byType(OwnerApp),
          matchesGoldenFile(
            '$_shots/${name.split(' ').first}/'
            '${(++number).toString().padLeft(2, '0')}_$page.png',
          ),
        );
      }

      Future<void> page(String name, Widget widget) async {
        Get.to<void>(() => widget);
        await look(name);
        Get.key.currentState!.pop();
        await settle(tester);
      }

      await open(tester, Routes.login);
      Get.find<AppearanceService>().setMode(mode);
      await look('login');
      await tester.tap(find.text('Create account').first);
      await look('sign_up');
      Get.offAllNamed<void>(Routes.resetPassword);
      await look('reset');
      Get.offAllNamed<void>(Routes.onboarding);
      await look('setup1');
      await tester.enterText(find.byType(TextFormField), 'Chai Khana');
      await tester.ensureVisible(find.text('Desi'));
      await tester.tap(find.text('Desi'));
      await tester.tap(find.text('Continue'));
      await look('setup2');
      await tester.ensureVisible(find.text('Mark on the map'));
      await tester.tap(find.text('Mark on the map'));
      await look('map');
      await tester.tap(find.text('Use my location'));
      await settle(tester);
      await tester.tap(find.text('Use this place'));
      await look('setup2_marked');
      await tester.tap(find.text('Continue'));
      await look('setup3');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField), '16');
      await look('setup4');
      await tester.tap(find.text('Continue'));
      await look('setup5');

      final rc = Get.find<RestaurantController>();
      rc.restaurant.value = RestaurantModel.fromMap({
        ..._restaurant,
        'image': '',
        'platform_status': 'pending',
        'status_reason': 'Please add a photo',
      });
      Get.offAllNamed<void>(Routes.home);
      await settle(tester);
      await messageGone(tester);
      await look('home_pending');
      final waitingOrders = Get.find<OrdersController>().orders.toList();
      Get.find<OrdersController>().orders.clear();
      Get.find<MenuManagerController>().items.clear();
      await look('home_steps');
      Get.find<OrdersController>().orders.assignAll(waitingOrders);
      await Get.find<MenuManagerController>().load();
      await tab(tester, 'Account');
      await look('account_new');
      await tab(tester, 'Home');
      rc.restaurant.value = RestaurantModel.fromMap(_restaurant);
      await look('home');
      await tab(tester, 'Orders');
      await look('orders_new');
      for (final (label, shot) in [
        ('In progress', 'orders_active'),
        ('Past', 'orders_past'),
      ]) {
        await tester.tap(find.textContaining(label).first);
        await look(shot);
      }
      final orders = Get.find<OrdersController>().orders;
      await page('order_new', OrderDetailsView(order: orders[0]));
      await page('order_active', OrderDetailsView(order: orders[1]));
      await tab(tester, 'Menu');
      await look('menu');
      showSheet(const CategoriesSheet());
      await look('categories');
      Get.key.currentState!.pop();
      await settle(tester);
      final menu = Get.find<MenuManagerController>();
      await page('dish_new', const MenuItemFormView());
      await page('dish_edit', MenuItemFormView(item: menu.items.first));
      await tab(tester, 'Deals');
      await look('deals');
      final offers = Get.find<OffersController>().offers;
      await page('deal_edit', OfferFormView(offer: offers.first));
      await tab(tester, 'Account');
      await look('account');
      for (final section in RestaurantSection.values) {
        await page('edit_${section.name}', RestaurantFormView.edit(section));
      }
      confirmDialog('Delete this deal?', 'Customers will no longer see it.');
      await look('dialog');
      Get.key.currentState!.pop();
      await settle(tester);
      showSuccess('Deal saved');
      await look('message');
      await messageGone(tester);
      menu
        ..categories.clear()
        ..items.clear();
      orders.clear();
      offers.clear();
      for (final label in ['Home', 'Orders', 'Menu', 'Deals']) {
        await tab(tester, label);
        await look('empty_$label');
      }
      await close(tester);
    });
  }
}
