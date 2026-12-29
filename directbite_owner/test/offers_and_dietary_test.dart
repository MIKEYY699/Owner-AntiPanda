import 'package:directbite_owner/app/controllers/offers_controller.dart';
import 'package:directbite_owner/app/controllers/restaurant_controller.dart';
import 'package:directbite_owner/app/data/models/menu_models.dart';
import 'package:directbite_owner/app/data/models/offer_models.dart';
import 'package:directbite_owner/app/data/repositories/offer_repository.dart';
import 'package:directbite_owner/app/data/repositories/restaurant_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _FakeOffers extends OfferRepository {
  final codes = <String>{};
  bool failOffer = true;
  int saved = 0;

  @override
  Future<CouponModel> addCoupon(Map<String, dynamic> data) async {
    if (!codes.add(data['code'] as String)) throw Exception('already used');
    return CouponModel.fromMap(data);
  }

  @override
  Future<void> deleteCoupon(String code) async => codes.remove(code);

  @override
  Future<OfferModel> addOffer(Map<String, dynamic> data) async {
    if (failOffer) throw Exception('connection lost');
    saved++;
    return OfferModel.fromMap({...data, 'id': 'o$saved'});
  }
}

void main() {
  test('vegetarian mark keeps other dietary tags', () {
    expect(MenuItemModel.withVegetarian(['Halal'], true), [
      'Halal',
      'Vegetarian',
    ]);
    expect(MenuItemModel.withVegetarian(['Halal', 'vegan'], true), [
      'Halal',
      'vegan',
    ]);
    expect(MenuItemModel.withVegetarian(['Halal', 'Vegetarian'], false), [
      'Halal',
    ]);
  });

  test('offers know when DirectBite has hidden them', () {
    final row = {'id': 'o', 'title': 'Deal'};
    expect(OfferModel.fromMap(row).isActive, isTrue);
    expect(OfferModel.fromMap({...row, 'is_active': false}).isActive, isFalse);
  });

  testWidgets('a failed deal frees its code so saving again works', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    final repo = _FakeOffers();
    final offers = OffersController(
      repo,
      RestaurantController(RestaurantRepository()),
    );
    Future<bool> save() => offers.saveOffer(
      title: 'Deal',
      description: '',
      expiresIn: '',
      tone: 'primary',
      discount: const DiscountInput(
        code: 'SAVE20',
        kind: 'percent',
        value: 20,
        minSpend: 0,
      ),
    );

    expect(await save(), isFalse);
    expect(repo.codes, isEmpty);

    repo.failOffer = false;
    expect(await save(), isTrue);
    expect(repo.codes, {'SAVE20'});
    expect(repo.saved, 1);
    // The new deal and its code show at once.
    expect(offers.offers.single.title, 'Deal');
    expect(offers.couponFor('SAVE20')?.value, 20);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
