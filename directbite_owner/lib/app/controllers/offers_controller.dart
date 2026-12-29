import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/helpers.dart';
import '../data/models/offer_models.dart';
import '../data/repositories/offer_repository.dart';
import 'restaurant_controller.dart';

/// Deals shown to customers, plus the optional discount code behind a deal.
class OffersController extends GetxController {
  OffersController(this._repo, this._restaurant);

  final OfferRepository _repo;
  final RestaurantController _restaurant;

  final offers = <OfferModel>[].obs;
  final coupons = <CouponModel>[].obs;
  final isLoading = true.obs;
  final isSaving = false.obs;

  RealtimeChannel? _channel;
  Timer? _reloadDebounce;

  String get _rid => _restaurant.id ?? '';

  @override
  void onReady() {
    super.onReady();
    _listen();
    load();
  }

  @override
  void onClose() {
    _reloadDebounce?.cancel();
    final channel = _channel;
    if (channel != null) _repo.unsubscribe(channel);
    super.onClose();
  }

  void _listen() {
    if (_rid.isEmpty) return;
    _channel = _repo.subscribe(_rid, onChange: _scheduleReload);
  }

  /// Our own changes also come back as live updates. Both use this one timer,
  /// so a save reloads the deals once; until then the saved row is shown.
  void _scheduleReload() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(
      const Duration(milliseconds: 700),
      () => load(silent: true),
    );
  }

  Future<void> load({bool silent = false}) async {
    if (_rid.isEmpty) {
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    try {
      offers.assignAll(await _repo.fetchOffers(_rid));
      coupons.assignAll(await _repo.fetchCoupons(_rid));
    } catch (e) {
      showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  void _showOffer(OfferModel offer) {
    final i = offers.indexWhere((other) => other.id == offer.id);
    i == -1 ? offers.add(offer) : offers[i] = offer;
  }

  void _showCoupon(CouponModel coupon) {
    final i = coupons.indexWhere((other) => other.code == coupon.code);
    i == -1 ? coupons.add(coupon) : coupons[i] = coupon;
  }

  CouponModel? couponFor(String? code) {
    if (code == null) return null;
    final i = coupons.indexWhere((c) => c.code == code);
    return i == -1 ? null : coupons[i];
  }

  Future<bool> saveOffer({
    OfferModel? existing,
    required String title,
    required String description,
    required String expiresIn,
    required String tone,
    DiscountInput? discount,
  }) async {
    isSaving.value = true;
    String? addedCode; // a code created now, removed again if the deal fails
    try {
      final oldCode = existing?.code;

      if (discount != null) {
        final couponData = <String, dynamic>{
          'kind': discount.kind,
          'value': discount.value,
          'max_discount': discount.kind == 'percent'
              ? discount.maxDiscount
              : null,
          'min_spend': discount.minSpend,
          'expires_at': discount.expiresAt?.toUtc().toIso8601String(),
          'max_uses': discount.maxUses,
          'max_uses_per_customer': discount.maxUsesPerCustomer,
          'description': CouponModel.describe(
            kind: discount.kind,
            value: discount.value,
            maxDiscount: discount.maxDiscount,
            minSpend: discount.minSpend,
          ),
        };
        if (oldCode == discount.code) {
          _showCoupon(await _repo.updateCoupon(discount.code, couponData));
        } else {
          _showCoupon(
            await _repo.addCoupon({
              ...couponData,
              'code': discount.code,
              'restaurant_id': _rid,
            }),
          );
          addedCode = discount.code;
        }
      }

      final offerData = <String, dynamic>{
        'title': title.trim(),
        'description': description.trim(),
        'expires_in': expiresIn.trim(),
        'tone': tone,
        'code': discount?.code,
        'min_spend': discount?.minSpend,
      };
      if (existing == null) {
        _showOffer(
          await _repo.addOffer({
            ...offerData,
            'restaurant_id': _rid,
            'sort_order': offers.length,
          }),
        );
      } else {
        _showOffer(await _repo.updateOffer(existing.id, offerData));
      }

      addedCode = null; // the deal is saved, so its code must stay

      if (oldCode != null && oldCode != discount?.code) {
        try {
          await _repo.deleteCoupon(oldCode);
        } catch (_) {
          showError(
            'The deal was saved, but the old code $oldCode could not be removed.',
          );
        }
      }

      _scheduleReload();
      return true;
    } catch (e) {
      final unusedCode = addedCode;
      if (unusedCode != null) {
        try {
          await _repo.deleteCoupon(unusedCode);
          coupons.removeWhere((coupon) => coupon.code == unusedCode);
        } catch (_) {
          // Still offline: the original error below is the useful one.
        }
      }
      showError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteOffer(OfferModel offer) async {
    try {
      await _repo.deleteOffer(offer.id);
      offers.removeWhere((other) => other.id == offer.id);
      _scheduleReload();
      if (offer.code != null) await _repo.deleteCoupon(offer.code!);
    } catch (e) {
      showError(e);
    }
  }
}
