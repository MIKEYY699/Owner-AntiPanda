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

  factory MenuCategoryModel.fromMap(Map<String, dynamic> m) =>
      MenuCategoryModel(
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
    this.sizes = const [],
    this.addOns = const [],
    this.dietary = const [],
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
  final List<MenuOptionModel> sizes;
  final List<MenuOptionModel> addOns;
  final List<String> dietary; // e.g. Vegetarian, Halal

  bool get hasDiscount => promoPrice != null && promoPrice! < price;
  bool get soldOut => stock == 'out';
  bool get isVegetarian => dietary.any(_isVegetarianTag);

  static bool _isVegetarianTag(String tag) =>
      const {'vegetarian', 'vegan'}.contains(tag.toLowerCase());

  /// [tags] with the vegetarian mark switched on or off. Other tags are kept.
  static List<String> withVegetarian(List<String> tags, bool vegetarian) {
    if (!vegetarian) {
      return tags.where((tag) => !_isVegetarianTag(tag)).toList();
    }
    return tags.any(_isVegetarianTag) ? tags : [...tags, 'Vegetarian'];
  }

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
    sizes: _parseOptions(m['sizes']),
    addOns: _parseOptions(m['add_ons']),
    dietary: ((m['dietary'] as List?) ?? const [])
        .map((tag) => tag.toString())
        .toList(),
  );

  static List<MenuOptionModel> _parseOptions(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map(
          (option) =>
              MenuOptionModel.fromMap(Map<String, dynamic>.from(option)),
        )
        .toList();
  }
}

class MenuOptionModel {
  const MenuOptionModel({required this.name, required this.price});

  final String name;
  final int price;

  factory MenuOptionModel.fromMap(Map<String, dynamic> map) => MenuOptionModel(
    name: (map['name'] as String?) ?? '',
    price: asInt(map['price']),
  );

  Map<String, dynamic> toMap() => {'name': name, 'price': price};
}
