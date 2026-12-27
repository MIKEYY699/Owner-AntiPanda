import 'package:directbite_owner/app/data/models/menu_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> menuItemRow({
    List<dynamic>? sizes,
    List<dynamic>? addOns,
  }) {
    final row = <String, dynamic>{
      'id': 'dish-1',
      'restaurant_id': 'restaurant-1',
      'category_id': 'category-1',
      'name': 'Noodles',
      'description': '',
      'price': 500,
      'image': '',
      'stock': 'in',
      'popular': false,
      'sort_order': 0,
    };
    if (sizes != null) row['sizes'] = sizes;
    if (addOns != null) row['add_ons'] = addOns;
    return row;
  }

  test('legacy menu rows default to no sizes or add-ons', () {
    final item = MenuItemModel.fromMap(menuItemRow());

    expect(item.sizes, isEmpty);
    expect(item.addOns, isEmpty);
  });

  test('parses size and add-on price choices', () {
    final item = MenuItemModel.fromMap(
      menuItemRow(
        sizes: [
          {'name': 'Small', 'price': 500},
          {'name': 'Large', 'price': 800},
        ],
        addOns: [
          {'name': 'Extra cheese', 'price': 100},
        ],
      ),
    );

    expect(item.sizes.map((option) => option.toMap()).toList(), [
      {'name': 'Small', 'price': 500},
      {'name': 'Large', 'price': 800},
    ]);
    expect(item.addOns.single.toMap(), {'name': 'Extra cheese', 'price': 100});
  });
}
