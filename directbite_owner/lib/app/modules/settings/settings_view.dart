import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/restaurant_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../widgets/common_widgets.dart';
import '../restaurant/restaurant_form_view.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = Get.find<RestaurantController>();
    final auth = Get.find<AuthController>();

    return Scaffold(
      appBar: buildAppBar(title: 'Settings', showBack: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Obx(() {
            final r = rc.restaurant.value;
            if (r == null) return const SizedBox.shrink();
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NetImage(url: r.image, width: 64, height: 64),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(r.cuisines.join(' · '), style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  _row(Icons.delivery_dining, 'Delivery fee', money(r.deliveryFee)),
                  _row(Icons.shopping_bag_outlined, 'Minimum order', money(r.minOrder)),
                  _row(Icons.timer_outlined, 'Delivery time', '${r.etaMin}–${r.etaMax} min'),
                  _row(Icons.schedule, 'Closes at', r.closesAt),
                  _row(Icons.place_outlined, 'Areas', r.zones.join(', ')),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Get.to(() => const RestaurantFormView(isNew: false)),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit restaurant details'),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 14),
          Obx(() => AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.account_circle_outlined, color: AppColors.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Signed in as', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                          Text(auth.email, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await confirmDialog('Sign out?', 'You can sign back in at any time.',
                  confirmLabel: 'Sign out');
              if (ok) auth.signOut();
            },
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
