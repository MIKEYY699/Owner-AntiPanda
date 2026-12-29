import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../core/helpers.dart';
import '../../data/models/offer_models.dart';
import '../../widgets/app_card.dart';

/// A deal as a ticket: what it gives on the left, how it works on the right.
class DealTicket extends StatelessWidget {
  const DealTicket({
    super.key,
    required this.offer,
    required this.coupon,
    this.onTap,
  });

  final OfferModel offer;
  final CouponModel? coupon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final coupon = this.coupon;
    final ended = coupon?.expiresAt?.isBefore(DateTime.now()) ?? false;
    final off = ended || !offer.isActive;
    final ink = off ? AppColors.mutedForeground : AppColors.primary;
    final rules = [
      if (coupon != null && coupon.minSpend > 0)
        'Orders above ${money(coupon.minSpend)}',
      if (coupon?.maxDiscount != null) 'up to ${money(coupon!.maxDiscount!)}',
      if (offer.expiresIn.isNotEmpty) offer.expiresIn,
    ].join(' · ');
    return AppCard(
      radius: 16,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 92,
              color: off ? AppColors.muted : AppColors.primarySoft,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
              alignment: Alignment.center,
              child: coupon == null
                  ? Icon(Icons.local_offer_rounded, size: 28, color: ink)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            coupon.kind == 'percent'
                                ? '${coupon.value}%'
                                : money(coupon.value),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: ink),
                          ),
                          Text(
                            'off',
                            style: AppText.detail.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.title,
                      style: AppText.name.copyWith(fontSize: 15.5),
                    ),
                    if (offer.description.isNotEmpty)
                      Text(
                        offer.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.detail,
                      ),
                    if (coupon != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: ink),
                        ),
                        child: Text(
                          coupon.code,
                          style: AppText.detail.copyWith(
                            color: ink,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                    if (rules.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(rules, style: AppText.detail),
                    ],
                    if (off) ...[
                      const SizedBox(height: 6),
                      Text(
                        offer.isActive
                            ? 'The code stopped working on '
                                  '${dateTimeOf(coupon!.expiresAt!)}'
                            : 'Hidden from customers by DirectBite',
                        style: AppText.detail.copyWith(
                          color: AppColors.destructive,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
