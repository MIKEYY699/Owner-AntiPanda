import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/offers_controller.dart';
import '../../core/app_theme.dart';
import '../../core/helpers.dart';
import '../../data/models/offer_models.dart';
import '../../widgets/common_widgets.dart';
import 'offer_form_view.dart';

Color toneColor(String tone) {
  switch (tone) {
    case 'accent':
      return AppColors.success;
    case 'warning':
      return AppColors.warning;
    default:
      return AppColors.primary;
  }
}

class OffersView extends StatelessWidget {
  const OffersView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OffersController>();

    return Scaffold(
      appBar: buildAppBar(title: 'Deals & discounts', showBack: false),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'offers-new-deal',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New deal'),
        onPressed: () => Get.to(() => const OfferFormView()),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.offers.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => controller.load(silent: true),
          child: controller.offers.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: 440,
                      child: EmptyState(
                        icon: Icons.local_offer_outlined,
                        title: 'No deals yet',
                        message:
                            'Create a deal or a discount code to bring in more customers.',
                        actionLabel: 'Create a deal',
                        onAction: () => Get.to(() => const OfferFormView()),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: controller.offers.length,
                  itemBuilder: (context, i) => _OfferCard(offer: controller.offers[i]),
                ),
        );
      }),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});

  final OfferModel offer;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OffersController>();
    final color = toneColor(offer.tone);
    final coupon = controller.couponFor(offer.code);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => Get.to(() => OfferFormView(offer: offer)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 70,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(offer.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                if (offer.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(offer.description, style: const TextStyle(color: AppColors.muted)),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (!offer.isActive)
                      const StatusPill(
                        text: 'Hidden from customers by DirectBite',
                        color: AppColors.danger,
                        background: AppColors.dangerSoft,
                      ),
                    if (offer.code != null)
                      StatusPill(text: 'Code ${offer.code}', color: color, background: color.withAlpha(30)),
                    if (coupon != null)
                      StatusPill(
                        text: CouponModel.describe(
                          kind: coupon.kind,
                          value: coupon.value,
                          maxDiscount: coupon.maxDiscount,
                          minSpend: coupon.minSpend,
                        ),
                        color: AppColors.success,
                        background: AppColors.successSoft,
                      ),
                    if (offer.expiresIn.isNotEmpty)
                      StatusPill(
                        text: offer.expiresIn,
                        color: AppColors.muted,
                        background: AppColors.border,
                      ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') {
                Get.to(() => OfferFormView(offer: offer));
              } else if (v == 'delete') {
                final ok = await confirmDialog(
                  'Delete this deal?',
                  offer.code == null
                      ? 'Customers will no longer see it.'
                      : 'Its discount code ${offer.code} will stop working too.',
                );
                if (ok) controller.deleteOffer(offer);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: AppColors.danger)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
