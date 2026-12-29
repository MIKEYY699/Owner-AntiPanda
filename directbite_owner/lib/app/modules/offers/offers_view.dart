import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/offers_controller.dart';
import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../widgets/app_card.dart';
import '../../widgets/net_image.dart';
import '../../widgets/tab_page.dart';
import '../../widgets/top_bar.dart';
import 'deal_ticket.dart';
import 'offer_form_view.dart';
import '../../widgets/motion.dart';

class OffersView extends StatelessWidget {
  const OffersView({super.key});

  void _add() => Get.to<void>(() => const OfferFormView());

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OffersController>();
    return Obx(() {
      final offers = controller.offers;
      return TabPage(
        title: 'Deals',
        actions: [
          if (offers.isNotEmpty) TopBarButton(label: 'New deal', onTap: _add),
        ],
        child: FadeSwap(
          fill: true,
          child: controller.isLoading.value && offers.isEmpty
              ? const LoadingList(key: ValueKey('loading'), rowHeight: 96)
              : RevealScope(
                  key: ValueKey(offers.isEmpty),
                  child: RefreshList(
                    onRefresh: () => controller.load(silent: true),
                    itemCount: offers.isEmpty ? 1 : offers.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: offers.isEmpty
                          ? _Ideas(onOwn: _add)
                          : Reveal(
                              key: ValueKey(offers[i].id),
                              id: offers[i].id,
                              index: i,
                              child: DealTicket(
                                offer: offers[i],
                                coupon: controller.couponFor(offers[i].code),
                                onTap: () => Get.to<void>(
                                  () => OfferFormView(offer: offers[i]),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
        ),
      );
    });
  }
}

/// Deals to start from. Each opens the form filled in, and saves nothing yet.
class _Ideas extends StatelessWidget {
  const _Ideas({required this.onOwn});

  final VoidCallback onOwn;

  static const _ideas = [
    DealIdea(
      icon: Icons.percent_rounded,
      title: '10% off your order',
      description: 'On everything on our menu',
      kind: 'percent',
      value: 10,
      maxDiscount: 250,
      minSpend: 500,
    ),
    DealIdea(
      icon: Icons.payments_outlined,
      title: 'Rs 200 off big orders',
      description: 'When you order for Rs 2,000 or more',
      kind: 'fixed',
      value: 200,
      minSpend: 2000,
    ),
    DealIdea(
      icon: Icons.local_drink_outlined,
      title: 'Free drink with every meal',
      description: 'One soft drink with each main dish',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: revealAll([
        Text(
          'Deals show up on the customer’s Home page. Start with an idea, '
          'and change it as you like.',
          style: AppText.detail.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 16),
        for (final idea in _ideas) ...[
          AppCard(
            radius: 16,
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            onTap: () => Get.to<void>(() => OfferFormView(idea: idea)),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(idea.icon, size: 22, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(idea.title, style: AppText.name),
                      Text(idea.description, style: AppText.detail),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.mutedForeground,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        FilledButton(onPressed: onOwn, child: const Text('Create my own deal')),
      ]),
    );
  }
}
