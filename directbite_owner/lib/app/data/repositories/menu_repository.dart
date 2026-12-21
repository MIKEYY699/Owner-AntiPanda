import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/menu_models.dart';

class MenuRepository {
  SupabaseClient get _db => Supabase.instance.client;

  Future<List<MenuCategoryModel>> fetchCategories(String restaurantId) async {
    final rows = await _db
        .from('menu_categories')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('sort_order');
    return rows.map((r) => MenuCategoryModel.fromMap(r)).toList();
  }

  Future<List<MenuItemModel>> fetchItems(String restaurantId) async {
    final rows = await _db
        .from('menu_items')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('sort_order');
    return rows.map((r) => MenuItemModel.fromMap(r)).toList();
  }

  Future<void> addCategory(Map<String, dynamic> data) async {
    await _db.from('menu_categories').insert(data);
  }

  Future<void> updateCategory(String id, Map<String, dynamic> data) async {
    await _db.from('menu_categories').update(data).eq('id', id).select().single();
  }

  /// Also removes every dish inside the category.
  Future<void> deleteCategory(String id) async {
    await _db.from('menu_categories').delete().eq('id', id);
  }

  Future<void> addItem(Map<String, dynamic> data) async {
    await _db.from('menu_items').insert(data);
  }

  Future<void> updateItem(String id, Map<String, dynamic> data) async {
    await _db.from('menu_items').update(data).eq('id', id).select().single();
  }

  Future<void> deleteItem(String id) async {
    await _db.from('menu_items').delete().eq('id', id);
  }
}
