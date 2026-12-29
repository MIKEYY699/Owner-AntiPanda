import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/menu_manager_controller.dart';
import '../../core/app_text.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_tile.dart';
import '../menu/menu_item_form_view.dart';
import '../offers/offer_form_view.dart';
import '../restaurant/restaurant_form_view.dart';

/// The things owners change most, one tap away.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  void _addDish() {
    // A dish needs a category, and the Menu tab helps to make the first ones.
    if (Get.find<MenuManagerController>().categories.isEmpty) {
      Get.find<HomeController>().changeTab(2);
    } else {
      Get.to<void>(() => const MenuItemFormView());
    }
  }

  void _edit(RestaurantSection section) =>
      Get.to<void>(() => RestaurantFormView.edit(section));

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.restaurant_rounded, 'Add dish', _addDish),
      (
        Icons.local_offer_outlined,
        'New deal',
        () => Get.to<void>(() => const OfferFormView()),
      ),
      (Icons.schedule_rounded, 'Hours', () => _edit(RestaurantSection.hours)),
      (
        Icons.delivery_dining_outlined,
        'Delivery',
        () => _edit(RestaurantSection.delivery),
      ),
    ];
    final columns = MediaQuery.textScalerOf(context).scale(10) > 13 ? 2 : 4;
    return Column(
      children: [
        for (var start = 0; start < items.length; start += columns)
          Padding(
            padding: EdgeInsets.only(top: start == 0 ? 0 : 10),
            child: Row(
              children: [
                for (final (index, (icon, label, onTap))
                    in items.skip(start).take(columns).indexed) ...[
                  if (index > 0) const SizedBox(width: 10),
                  Expanded(
                    child: AppCard(
                      radius: 16,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 14,
                      ),
                      onTap: onTap,
                      child: Column(
                        children: [
                          IconTile(icon, size: 42),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: AppText.name.copyWith(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
