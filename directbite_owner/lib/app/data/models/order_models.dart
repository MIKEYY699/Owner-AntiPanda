import 'package:latlong2/latlong.dart';

import 'model_utils.dart';

class OrderStatus {
  static const placed = 'placed';
  static const confirmed = 'confirmed';
  static const preparing = 'preparing';
  static const onTheWay = 'on_the_way';
  static const delivered = 'delivered';
  static const cancelled = 'cancelled';

  static const active = [confirmed, preparing, onTheWay];
  static const finished = [delivered, cancelled];

  static String label(String s) {
    switch (s) {
      case placed:
        return 'New';
      case confirmed:
        return 'Accepted';
      case preparing:
        return 'Preparing';
      case onTheWay:
        return 'On the way';
      case delivered:
        return 'Delivered';
      case cancelled:
        return 'Cancelled';
      default:
        return s;
    }
  }

  /// The next step in the normal flow (null when there is none).
  static String? next(String s) {
    switch (s) {
      case placed:
        return confirmed;
      case confirmed:
        return preparing;
      case preparing:
        return onTheWay;
      case onTheWay:
        return delivered;
      default:
        return null;
    }
  }

  static String nextLabel(String s) {
    switch (s) {
      case placed:
        return 'Accept';
      case confirmed:
        return 'Start preparing';
      case preparing:
        return 'Out for delivery';
      case onTheWay:
        return 'Mark delivered';
      default:
        return '';
    }
  }

  static bool canCancel(String s) =>
      s == placed || s == confirmed || s == preparing;
}

class OrderItemModel {
  const OrderItemModel({
    required this.name,
    required this.quantity,
    required this.instructions,
    required this.modifiers,
    required this.lineTotal,
  });

  final String name;
  final int quantity;
  final String instructions;
  final List<String> modifiers;
  final int lineTotal;

  factory OrderItemModel.fromMap(Map<String, dynamic> m) => OrderItemModel(
    name: m['name'] as String,
    quantity: asInt(m['quantity'], 1),
    instructions: (m['instructions'] as String?) ?? '',
    modifiers: ((m['modifiers'] as List?) ?? const [])
        .map(
          (e) => e is Map
              ? (e['label'] ?? e['name'] ?? '').toString()
              : e.toString(),
        )
        .where((s) => s.isNotEmpty)
        .toList(),
    lineTotal: asInt(m['line_total']),
  );
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.reference,
    required this.status,
    required this.subtotal,
    required this.discount,
    required this.deliveryFee,
    required this.tax,
    required this.serviceFee,
    required this.total,
    this.couponCode,
    required this.paymentMethod,
    required this.deliveryAddress,
    required this.placedAt,
    this.customerName,
    this.customerPhone,
    this.place,
    required this.items,
  });

  final String id;
  final String reference;
  final String status;
  final int subtotal;
  final int discount;
  final int deliveryFee;
  final int tax;
  final int serviceFee;
  final int total;
  final String? couponCode;
  final String paymentMethod;
  final String deliveryAddress;
  final DateTime placedAt;
  final String? customerName;
  final String? customerPhone;

  /// Where to deliver, on the map.
  final LatLng? place;
  final List<OrderItemModel> items;

  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  factory OrderModel.fromMap(Map<String, dynamic> m) => OrderModel(
    id: m['id'] as String,
    reference: m['reference'] as String,
    status: (m['status'] as String?) ?? OrderStatus.placed,
    subtotal: asInt(m['subtotal']),
    discount: asInt(m['discount']),
    deliveryFee: asInt(m['delivery_fee']),
    tax: asInt(m['tax']),
    serviceFee: asInt(m['service_fee']),
    total: asInt(m['total']),
    couponCode: m['coupon_code'] as String?,
    paymentMethod: (m['payment_method'] as String?) ?? '',
    deliveryAddress: (m['delivery_address'] as String?) ?? '',
    placedAt: asDate(m['placed_at']),
    customerName: m['customer_name'] as String?,
    customerPhone: m['customer_phone'] as String?,
    place: asPlace(m['delivery_lat'], m['delivery_lng']),
    items: ((m['order_items'] as List?) ?? const [])
        .map((e) => OrderItemModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );

  /// Whether [row] says the same about everything that can change later on.
  bool matches(Map<String, dynamic> row) =>
      row['status'] == status &&
      ((row['delivery_address'] as String?) ?? '') == deliveryAddress &&
      row['customer_name'] == customerName &&
      row['customer_phone'] == customerPhone;

  OrderModel copyWith({String? status}) => OrderModel(
    id: id,
    reference: reference,
    status: status ?? this.status,
    subtotal: subtotal,
    discount: discount,
    deliveryFee: deliveryFee,
    tax: tax,
    serviceFee: serviceFee,
    total: total,
    couponCode: couponCode,
    paymentMethod: paymentMethod,
    deliveryAddress: deliveryAddress,
    placedAt: placedAt,
    customerName: customerName,
    customerPhone: customerPhone,
    place: place,
    items: items,
  );
}
