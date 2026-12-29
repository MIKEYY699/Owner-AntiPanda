import 'model_utils.dart';

class OfferModel {
  const OfferModel({
    required this.id,
    required this.restaurantId,
    required this.title,
    required this.description,
    this.code,
    this.minSpend,
    required this.expiresIn,
    required this.tone,
    required this.sortOrder,
    this.isActive = true,
  });

  final String id;
  final String restaurantId;
  final String title;
  final String description;
  final String? code;
  final int? minSpend;
  final String expiresIn;
  final String tone; // primary | accent | warning
  final int sortOrder;
  final bool isActive; // false when DirectBite has hidden it from customers

  factory OfferModel.fromMap(Map<String, dynamic> m) => OfferModel(
        id: m['id'] as String,
        restaurantId: (m['restaurant_id'] as String?) ?? '',
        title: m['title'] as String,
        description: (m['description'] as String?) ?? '',
        code: m['code'] as String?,
        minSpend: m['min_spend'] == null ? null : asInt(m['min_spend']),
        expiresIn: (m['expires_in'] as String?) ?? '',
        tone: (m['tone'] as String?) ?? 'primary',
        sortOrder: asInt(m['sort_order']),
        isActive: (m['is_active'] as bool?) ?? true,
      );
}

class CouponModel {
  const CouponModel({
    required this.code,
    required this.kind,
    required this.value,
    this.maxDiscount,
    required this.minSpend,
    required this.description,
    required this.active,
    this.expiresAt,
    this.maxUses,
    this.maxUsesPerCustomer,
  });

  final String code;
  final String kind; // percent | fixed
  final int value;
  final int? maxDiscount;
  final int minSpend;
  final String description;
  final bool active;
  final DateTime? expiresAt;
  final int? maxUses;
  final int? maxUsesPerCustomer;

  factory CouponModel.fromMap(Map<String, dynamic> m) => CouponModel(
        code: m['code'] as String,
        kind: m['kind'] as String,
        value: asInt(m['value']),
        maxDiscount: m['max_discount'] == null ? null : asInt(m['max_discount']),
        minSpend: asInt(m['min_spend']),
        description: (m['description'] as String?) ?? '',
        active: (m['active'] as bool?) ?? true,
        expiresAt: m['expires_at'] == null ? null : DateTime.tryParse(m['expires_at'] as String)?.toLocal(),
        maxUses: m['max_uses'] == null ? null : asInt(m['max_uses']),
        maxUsesPerCustomer: m['max_uses_per_customer'] == null ? null : asInt(m['max_uses_per_customer']),
      );

  /// Plain-English description such as "10% off, up to Rs 250, on orders above Rs 1000".
  static String describe({
    required String kind,
    required int value,
    int? maxDiscount,
    required int minSpend,
  }) {
    final base = kind == 'percent' ? '$value% off' : 'Rs $value off';
    final cap = (kind == 'percent' && maxDiscount != null) ? ', up to Rs $maxDiscount' : '';
    final min = minSpend > 0 ? ', on orders above Rs $minSpend' : '';
    return '$base$cap$min';
  }
}

/// What the owner types into the "discount code" part of the deal form.
class DiscountInput {
  const DiscountInput({
    required this.code,
    required this.kind,
    required this.value,
    this.maxDiscount,
    required this.minSpend,
    this.expiresAt,
    this.maxUses,
    this.maxUsesPerCustomer,
  });

  final String code;
  final String kind;
  final int value;
  final int? maxDiscount;
  final int minSpend;
  final DateTime? expiresAt;
  final int? maxUses;
  final int? maxUsesPerCustomer;
}
