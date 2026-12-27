import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/menu_models.dart';

class MenuRepository {
  SupabaseClient get _db => Supabase.instance.client;

  RealtimeChannel subscribe(
    String restaurantId, {
    required void Function() onChange,
  }) {
    final filter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'restaurant_id',
      value: restaurantId,
    );
    return _db
        .channel('owner-menu-$restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'menu_categories',
          filter: filter,
          callback: (payload) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'menu_items',
          filter: filter,
          callback: (payload) => onChange(),
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _db.removeChannel(channel);
  }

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
    await _db
        .from('menu_categories')
        .update(data)
        .eq('id', id)
        .select()
        .single();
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

  Future<String> uploadImage(
    String path,
    Uint8List bytes,
    String contentType,
  ) async {
    final storage = _db.storage.from('menu-images');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );
    return storage.getPublicUrl(path);
  }
}
