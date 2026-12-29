import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/offer_models.dart';

class OfferRepository {
  SupabaseClient get _db => Supabase.instance.client;

  /// Live updates for deals. The database sends none for coupons, and asking
  /// for them here would stop the ones for deals as well.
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
        .channel('owner-offers-$restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'offers',
          filter: filter,
          callback: (payload) => onChange(),
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _db.removeChannel(channel);
  }

  Future<List<OfferModel>> fetchOffers(String restaurantId) async {
    final rows = await _db
        .from('offers')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('sort_order', ascending: true);
    return rows.map((r) => OfferModel.fromMap(r)).toList();
  }

  Future<List<CouponModel>> fetchCoupons(String restaurantId) async {
    final rows = await _db.from('coupons').select().eq('restaurant_id', restaurantId);
    return rows.map((r) => CouponModel.fromMap(r)).toList();
  }

  Future<OfferModel> addOffer(Map<String, dynamic> data) async {
    final row = await _db.from('offers').insert(data).select().single();
    return OfferModel.fromMap(row);
  }

  Future<OfferModel> updateOffer(String id, Map<String, dynamic> data) async {
    final row = await _db
        .from('offers')
        .update(data)
        .eq('id', id)
        .select()
        .single();
    return OfferModel.fromMap(row);
  }

  Future<void> deleteOffer(String id) async {
    await _db.from('offers').delete().eq('id', id);
  }

  Future<CouponModel> addCoupon(Map<String, dynamic> data) async {
    final row = await _db.from('coupons').insert(data).select().single();
    return CouponModel.fromMap(row);
  }

  Future<CouponModel> updateCoupon(
    String code,
    Map<String, dynamic> data,
  ) async {
    final row = await _db
        .from('coupons')
        .update(data)
        .eq('code', code)
        .select()
        .single();
    return CouponModel.fromMap(row);
  }

  Future<void> deleteCoupon(String code) async {
    await _db.from('coupons').delete().eq('code', code);
  }
}
