import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/restaurant_model.dart';

/// Talks to the "restaurants" table. Controllers never call Supabase directly.
class RestaurantRepository {
  SupabaseClient get _db => Supabase.instance.client;

  Future<RestaurantModel?> fetchMine(String ownerId) async {
    final rows = await _db
        .from('restaurants')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at')
        .limit(1);
    if (rows.isEmpty) return null;
    return RestaurantModel.fromMap(rows.first);
  }

  Future<RestaurantModel> create(Map<String, dynamic> data) async {
    final row = await _db.from('restaurants').insert(data).select().single();
    return RestaurantModel.fromMap(row);
  }

  Future<RestaurantModel> update(String id, Map<String, dynamic> data) async {
    final row = await _db.from('restaurants').update(data).eq('id', id).select().single();
    return RestaurantModel.fromMap(row);
  }
}
