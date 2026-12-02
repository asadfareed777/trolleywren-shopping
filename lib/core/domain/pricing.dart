import 'dart:math' as math;

import '../money.dart';
import 'cart.dart';

enum DeliveryOption {
  standard('Standard', '3–5 business days', 499, 3, 5),
  express('Express', '1–2 business days', 1299, 1, 2);

  const DeliveryOption(this.label, this.eta, this.feeCents, this.minDays, this.maxDays);
  final String label;
  final String eta;
  final int feeCents;
  final int minDays;
  final int maxDays;

  /// `Fri, 4 Dec – Sun, 6 Dec`
  String window(DateTime from) =>
      '${shortDate(from.add(Duration(days: minDays)))} – ${shortDate(from.add(Duration(days: maxDays)))}';
}

class Promo {
  const Promo({
    required this.code,
    required this.description,
    this.percentOff = 0,
    this.amountOffCents = 0,
    this.freeShipping = false,
    this.minSubtotalCents = 0,
  });

  final String code;
  final String description;
  final int percentOff;
  final int amountOffCents;
  final bool freeShipping;
  final int minSubtotalCents;
}

class PromoCheck {
  const PromoCheck.valid(Promo this.promo) : error = null;
  const PromoCheck.invalid(String this.error) : promo = null;

  final Promo? promo;
  final String? error;
  bool get isValid => promo != null;
}

class PriceSummary {
  const PriceSummary({
    required this.itemCount,
    required this.subtotalCents,
    required this.discountCents,
    required this.shippingCents,
    required this.taxCents,
    required this.delivery,
    required this.amountToFreeShippingCents,
    required this.freeShippingThresholdCents,
    this.promo,
    this.promoError,
  });

  final int itemCount;
  final int subtotalCents;
  final int discountCents;
  final int shippingCents;
  final int taxCents;
  final DeliveryOption delivery;
  final int amountToFreeShippingCents;
  final int freeShippingThresholdCents;

  /// The promo actually applied, if the saved code is still valid for this bag.
  final Promo? promo;

  /// Why a saved promo code no longer applies (for example the bag shrank).
  final String? promoError;

  int get totalCents => subtotalCents - discountCents + shippingCents + taxCents;
  bool get qualifiesForFreeShipping => amountToFreeShippingCents == 0;
  double get freeShippingProgress =>
      freeShippingThresholdCents == 0 ? 1.0 : math.min(1.0, subtotalCents / freeShippingThresholdCents);
}

/// Shipping, promo and tax rules. Pure and deterministic, so every number in the UI
/// comes from one tested place.
class PricingPolicy {
  const PricingPolicy({
    this.freeShippingThresholdCents = 7500,
    this.taxPercent = 8,
    this.promos = defaultPromos,
  });

  static const defaultPromos = <Promo>[
    Promo(code: 'WELCOME10', description: '10% off your order', percentOff: 10, minSubtotalCents: 3000),
    Promo(code: 'SAVE15', description: '\$15 off orders over \$100', amountOffCents: 1500, minSubtotalCents: 10000),
    Promo(code: 'SHIPFREE', description: 'Free standard shipping', freeShipping: true),
  ];

  final int freeShippingThresholdCents;
  final num taxPercent;
  final List<Promo> promos;

  PromoCheck checkPromo(String code, int subtotalCents) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return const PromoCheck.invalid('Enter a promo code');
    Promo? match;
    for (final p in promos) {
      if (p.code == normalized) match = p;
    }
    if (match == null) return PromoCheck.invalid('$normalized isn’t a valid code');
    if (subtotalCents < match.minSubtotalCents) {
      return PromoCheck.invalid('Add ${(match.minSubtotalCents - subtotalCents).money} more to use $normalized');
    }
    return PromoCheck.valid(match);
  }

  int shippingCents(DeliveryOption delivery, int subtotalCents, Promo? promo) {
    if (subtotalCents == 0) return 0;
    final free = subtotalCents >= freeShippingThresholdCents || (promo?.freeShipping ?? false);
    if (delivery == DeliveryOption.standard && free) return 0;
    return delivery.feeCents;
  }

  PriceSummary summarize(Cart cart, {DeliveryOption delivery = DeliveryOption.standard}) {
    final subtotal = cart.subtotalCents;
    Promo? promo;
    String? promoError;
    final code = cart.promoCode;
    if (code != null) {
      final check = checkPromo(code, subtotal);
      promo = check.promo;
      promoError = check.error;
    }

    final rawDiscount = promo == null ? 0 : percentOf(subtotal, promo.percentOff) + promo.amountOffCents;
    final discount = math.min(rawDiscount, subtotal);
    final tax = percentOf(subtotal - discount, taxPercent);
    return PriceSummary(
      itemCount: cart.itemCount,
      subtotalCents: subtotal,
      discountCents: discount,
      shippingCents: shippingCents(delivery, subtotal, promo),
      taxCents: tax,
      delivery: delivery,
      amountToFreeShippingCents: math.max(0, freeShippingThresholdCents - subtotal),
      freeShippingThresholdCents: freeShippingThresholdCents,
      promo: promo,
      promoError: promoError,
    );
  }
}
