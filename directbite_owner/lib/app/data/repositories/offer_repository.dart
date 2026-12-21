import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/offer_models.dart';

class OfferRepository {
  SupabaseClient get _db => Supabase.instance.client;

  Future<List<OfferModel>> fetchOffers(String restaurantId) async {
    final rows = await _db
        .from('offers')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('sort_order');
    return rows.map((r) => OfferModel.fromMap(r)).toList();
  }

  Future<List<CouponModel>> fetchCoupons(String restaurantId) async {
    final rows = await _db.from('coupons').select().eq('restaurant_id', restaurantId);
    return rows.map((r) => CouponModel.fromMap(r)).toList();
  }

  Future<void> addOffer(Map<String, dynamic> data) async {
    await _db.from('offers').insert(data);
  }

  Future<void> updateOffer(String id, Map<String, dynamic> data) async {
    await _db.from('offers').update(data).eq('id', id).select().single();
  }

  Future<void> deleteOffer(String id) async {
    await _db.from('offers').delete().eq('id', id);
  }

  Future<void> addCoupon(Map<String, dynamic> data) async {
    await _db.from('coupons').insert(data);
  }

  Future<void> updateCoupon(String code, Map<String, dynamic> data) async {
    await _db.from('coupons').update(data).eq('code', code).select().single();
  }

  Future<void> deleteCoupon(String code) async {
    await _db.from('coupons').delete().eq('code', code);
  }
}
