import 'dart:math';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/helpers.dart';
import '../data/models/restaurant_model.dart';
import '../data/repositories/restaurant_repository.dart';

/// Holds the owner's restaurant for the whole app.
/// (One restaurant per owner in this first version.)
class RestaurantController extends GetxController {
  RestaurantController(this._repo);

  final RestaurantRepository _repo;

  final Rxn<RestaurantModel> restaurant = Rxn<RestaurantModel>();
  final isSaving = false.obs;
  RealtimeChannel? _channel;

  String? get id => restaurant.value?.id;

  Future<RestaurantModel?> loadMine() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return null;
    restaurant.value = await _repo.fetchMine(uid);
    _listen();
    return restaurant.value;
  }

  void clear() {
    _stopListening();
    restaurant.value = null;
  }

  // When the admin approves, pauses or edits this restaurant, update the app at once.
  void _listen() {
    _stopListening();
    final restaurantId = restaurant.value?.id;
    if (restaurantId == null) return;
    _channel = Supabase.instance.client
        .channel('my-restaurant-$restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'restaurants',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: restaurantId,
          ),
          callback: (payload) {
            try {
              restaurant.value = RestaurantModel.fromMap(
                Map<String, dynamic>.from(payload.newRecord),
              );
            } catch (_) {
              // Ignore a malformed update; the next refresh will fix it.
            }
          },
        )
        .subscribe();
  }

  void _stopListening() {
    final channel = _channel;
    if (channel != null) Supabase.instance.client.removeChannel(channel);
    _channel = null;
  }

  Future<void> setStatus(String status) async {
    final current = restaurant.value;
    if (current == null || current.status == status) return;
    try {
      restaurant.value = await _repo.update(current.id, {'status': status});
    } catch (e) {
      showError(e);
    }
  }

  /// Creates (isNew) or updates the restaurant. Returns true when it worked.
  Future<bool> saveRestaurant(Map<String, dynamic> data, {required bool isNew}) async {
    isSaving.value = true;
    try {
      if (isNew) {
        final uid = Supabase.instance.client.auth.currentUser!.id;
        restaurant.value = await _createWithUniqueSlug({...data, 'owner_id': uid});
      } else {
        restaurant.value = await _repo.update(restaurant.value!.id, data);
      }
      showSuccess(isNew ? 'Your restaurant is ready!' : 'Details saved.');
      return true;
    } catch (e) {
      showError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<RestaurantModel> _createWithUniqueSlug(Map<String, dynamic> data) async {
    final base = _slugify(data['name'] as String);
    try {
      return await _repo.create({...data, 'slug': base});
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
      final suffix = (1000 + Random().nextInt(9000)).toString();
      return _repo.create({...data, 'slug': '$base-$suffix'});
    }
  }

  String _slugify(String name) {
    final s = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return s.isEmpty ? 'restaurant' : s;
  }
}
