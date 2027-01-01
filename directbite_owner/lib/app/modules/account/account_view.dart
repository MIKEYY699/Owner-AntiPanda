import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/restaurant_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/appearance_controls.dart';
import '../../widgets/link_row.dart';
import '../../widgets/net_image.dart';
import '../../widgets/tab_page.dart';
import '../restaurant/restaurant_form_view.dart';
import '../../widgets/motion.dart';
import '../../services/service_area.dart';

/// What customers see about the restaurant, and this account.
class AccountView extends StatelessWidget {
  const AccountView({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = Get.find<RestaurantController>();
    final auth = Get.find<AuthController>();
    return TabPage(
      title: 'Account',
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        child: Obx(() {
          final restaurant = rc.restaurant.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: revealAll([
              if (restaurant != null) ...[
                _Storefront(restaurant: restaurant),
                const _GroupTitle('Your restaurant'),
                LinkGroup(
                  children: [
                    _link(
                      RestaurantSection.basics,
                      Icons.storefront_outlined,
                      restaurant.cuisines.join(', '),
                    ),
                    _link(
                      RestaurantSection.location,
                      Icons.place_outlined,
                      restaurant.place == null
                          ? 'Not on the map yet'
                          : ServiceArea.current.value.name,
                    ),
                    _link(
                      RestaurantSection.delivery,
                      Icons.delivery_dining_outlined,
                      '${money(restaurant.deliveryFee)} · '
                      '${restaurant.etaMin}–${restaurant.etaMax} min',
                    ),
                    _link(
                      RestaurantSection.tax,
                      Icons.receipt_long_outlined,
                      restaurant.taxPercent == 0
                          ? 'No GST added'
                          : '${restaurant.taxPercent}% added to each order',
                    ),
                    _link(
                      RestaurantSection.hours,
                      Icons.schedule_rounded,
                      (restaurant.opensAt ?? '').isEmpty
                          ? 'Until ${restaurant.closesAt}'
                          : '${restaurant.opensAt} to ${restaurant.closesAt}',
                    ),
                    _link(
                      RestaurantSection.photo,
                      Icons.image_outlined,
                      [
                        if (restaurant.image.isEmpty) 'No photo yet',
                        restaurant.offer ?? 'No headline offer',
                      ].join(' · '),
                    ),
                  ],
                ),
              ],
              const _GroupTitle('This app'),
              const AppearanceCard(),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () async {
                  final ok = await confirmDialog(
                    'Sign out?',
                    'You will not hear about new orders on this phone until '
                        'you sign in again.',
                    confirmLabel: 'Sign out',
                  );
                  if (ok) await auth.signOut();
                },
                child: const Text('Sign out'),
              ),
              if (auth.email.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Signed in as ${auth.email}',
                  textAlign: TextAlign.center,
                  style: AppText.detail,
                ),
              ],
            ]),
          );
        }),
      ),
    );
  }

  Widget _link(RestaurantSection section, IconData icon, String detail) =>
      LinkRow(
        icon: icon,
        title: section.title,
        detail: detail,
        onTap: () => Get.to<void>(() => RestaurantFormView.edit(section)),
      );
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// The restaurant with the details customers choose by.
class _Storefront extends StatelessWidget {
  const _Storefront({required this.restaurant});

  final RestaurantModel restaurant;

  void _editPhoto() => Get.to<void>(
    () => const RestaurantFormView.edit(RestaurantSection.photo),
  );

  @override
  Widget build(BuildContext context) {
    final offer = restaurant.offer?.trim() ?? '';
    return AppCard(
      radius: 18,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: restaurant.image.isEmpty
                ? 'Add a photo'
                : 'Change the photo',
            child: InkWell(
              onTap: _editPhoto,
              child: restaurant.image.isEmpty
                  ? Container(
                      height: 130,
                      color: AppColors.primarySoft,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 28,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Add a photo of your food',
                            style: AppText.name.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    )
                  : NetImage(
                      url: restaurant.image,
                      width: double.infinity,
                      height: 150,
                      radius: 0,
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        restaurant.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    if (restaurant.reviewCount > 0) ...[
                      const SizedBox(width: 10),
                      Icon(
                        Icons.star_rounded,
                        size: 19,
                        color: AppColors.warning,
                        semanticLabel: 'Rating',
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${restaurant.rating.toStringAsFixed(1)} '
                        '(${restaurant.reviewCount})',
                        style: AppText.name,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(restaurant.cuisines.join(', '), style: AppText.detail),
                Text(
                  '${restaurant.etaMin}–${restaurant.etaMax} min · '
                  '${restaurant.deliveryFee == 0 ? 'Free' : money(restaurant.deliveryFee)}'
                  ' delivery · ${money(restaurant.minOrder)} minimum',
                  style: AppText.detail,
                ),
                if (offer.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    offer,
                    style: AppText.detail.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
