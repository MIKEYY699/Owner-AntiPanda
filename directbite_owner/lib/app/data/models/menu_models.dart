import 'model_utils.dart';

class MenuCategoryModel {
  const MenuCategoryModel({
    required this.id,
    required this.restaurantId,
    required this.label,
    required this.sortOrder,
  });

  final String id;
  final String restaurantId;
  final String label;
  final int sortOrder;

  factory MenuCategoryModel.fromMap(Map<String, dynamic> m) => MenuCategoryModel(
        id: m['id'] as String,
        restaurantId: m['restaurant_id'] as String,
        label: m['label'] as String,
        sortOrder: asInt(m['sort_order']),
      );
}

class MenuItemModel {
  const MenuItemModel({
    required this.id,
    required this.restaurantId,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    this.promoPrice,
    required this.image,
    required this.stock,
    required this.popular,
    required this.sortOrder,
  });

  final String id;
  final String restaurantId;
  final String categoryId;
  final String name;
  final String description;
  final int price;
  final int? promoPrice;
  final String image;
  final String stock; // in | low | out
  final bool popular;
  final int sortOrder;

  bool get hasDiscount => promoPrice != null && promoPrice! < price;
  bool get soldOut => stock == 'out';

  factory MenuItemModel.fromMap(Map<String, dynamic> m) => MenuItemModel(
        id: m['id'] as String,
        restaurantId: m['restaurant_id'] as String,
        categoryId: m['category_id'] as String,
        name: m['name'] as String,
        description: (m['description'] as String?) ?? '',
        price: asInt(m['price']),
        promoPrice: m['promo_price'] == null ? null : asInt(m['promo_price']),
        image: (m['image'] as String?) ?? '',
        stock: (m['stock'] as String?) ?? 'in',
        popular: (m['popular'] as bool?) ?? false,
        sortOrder: asInt(m['sort_order']),
      );
}
