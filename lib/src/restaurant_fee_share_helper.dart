import 'dart:math' as math;

class FeeShareModes {
  static const String foodOnly = 'food_only';
  static const String commission = 'commission';
  static const String fullTotal = 'full_total';

  static const List<String> all = [foodOnly, commission, fullTotal];
}

class StripeFeeModes {
  static const String platform = 'platform';
  static const String split50 = 'split_50';
  static const String restaurant = 'restaurant';

  static const List<String> all = [platform, split50, restaurant];
}

class RestaurantFeeShareRule {
  static const double defaultCommissionPercent = 22.0;

  final String feeShareMode;
  final double platformCommissionPercent;
  final double platformCommissionFixed;
  final String stripeFeeMode;
  final bool restaurantReceivesDeliveryFee;

  const RestaurantFeeShareRule({
    this.feeShareMode = FeeShareModes.commission,
    this.platformCommissionPercent = defaultCommissionPercent,
    this.platformCommissionFixed = 0.0,
    this.stripeFeeMode = StripeFeeModes.platform,
    this.restaurantReceivesDeliveryFee = false,
  });

  static String normalizeMode(String? raw) {
    final cleaned = raw?.trim() ?? '';
    if (FeeShareModes.all.contains(cleaned)) return cleaned;
    return FeeShareModes.commission;
  }

  static String normalizeStripeFeeMode(String? raw) {
    final cleaned = raw?.trim() ?? '';
    if (StripeFeeModes.all.contains(cleaned)) return cleaned;
    return StripeFeeModes.platform;
  }

  static double sanitizePercent(
    num? raw, {
    double fallback = defaultCommissionPercent,
  }) {
    if (raw == null || raw.isNaN || raw.isInfinite) {
      return fallback.clamp(0.0, 100.0);
    }
    return raw.toDouble().clamp(0.0, 100.0);
  }

  static double sanitizeFixed(num? raw) {
    if (raw == null || raw.isNaN || raw.isInfinite) return 0.0;
    return math.max(0.0, RestaurantFeeShareHelper.roundCurrency(raw.toDouble()));
  }
}

class FeeShareBreakdown {
  final double totalAmount;
  final double foodAmount;
  final double deliveryFee;
  final double serviceFees;
  final double commissionAmount;
  final double estimatedStripeFee;
  final double restaurantStripeFee;
  final double restaurantTransferAmount;
  final double platformShareAmount;
  final double driverDeliveryShare;
  final double openFoodNetShare;

  const FeeShareBreakdown({
    required this.totalAmount,
    required this.foodAmount,
    required this.deliveryFee,
    required this.serviceFees,
    required this.commissionAmount,
    required this.estimatedStripeFee,
    required this.restaurantStripeFee,
    required this.restaurantTransferAmount,
    required this.platformShareAmount,
    required this.driverDeliveryShare,
    required this.openFoodNetShare,
  });
}

/// Shared fee-splitting calculator matching server-side Stripe Connect routing rules.
class RestaurantFeeShareHelper {
  static const double stripeEeaPercent = 0.015;
  static const double stripeEeaFixedFee = 0.25;

  static double roundCurrency(double value) => (value * 100).round() / 100.0;

  static FeeShareBreakdown calculateBreakdown({
    required double totalAmount,
    required double foodAmount,
    double deliveryFee = 0.0,
    double? foodGrossAmount,
    double discountAmount = 0.0,
    String promoFundedBy = 'shared',
    required RestaurantFeeShareRule rule,
  }) {
    final safeTotal = roundCurrency(math.max(0.0, totalAmount));
    final normalizedPromo = (promoFundedBy == 'openfood' || promoFundedBy == 'restaurant')
        ? promoFundedBy
        : 'shared';
    final safeDiscount = roundCurrency(math.max(0.0, discountAmount));
    if (safeTotal <= 0 && !(normalizedPromo == 'openfood' && ((foodGrossAmount ?? foodAmount) > 0 || deliveryFee > 0))) {
      return const FeeShareBreakdown(
        totalAmount: 0.0,
        foodAmount: 0.0,
        deliveryFee: 0.0,
        serviceFees: 0.0,
        commissionAmount: 0.0,
        estimatedStripeFee: 0.0,
        restaurantStripeFee: 0.0,
        restaurantTransferAmount: 0.0,
        platformShareAmount: 0.0,
        driverDeliveryShare: 0.0,
        openFoodNetShare: 0.0,
      );
    }

    final safeFood = normalizedPromo == 'openfood'
        ? roundCurrency(math.max(0.0, foodAmount))
        : roundCurrency(foodAmount.clamp(0.0, safeTotal));
    final safeFoodGross = foodGrossAmount != null
        ? roundCurrency(math.max(0.0, foodGrossAmount))
        : roundCurrency(safeFood + safeDiscount);
    final safeDelivery = roundCurrency(math.max(0.0, deliveryFee));
    final serviceFees = roundCurrency(math.max(0.0, safeTotal - safeFood - safeDelivery));

    final mode = RestaurantFeeShareRule.normalizeMode(rule.feeShareMode);
    final stripeMode = RestaurantFeeShareRule.normalizeStripeFeeMode(rule.stripeFeeMode);
    final percent = RestaurantFeeShareRule.sanitizePercent(rule.platformCommissionPercent);
    final fixed = RestaurantFeeShareRule.sanitizeFixed(rule.platformCommissionFixed);

    final estimatedStripeFee = safeTotal > 0
        ? math.min(
            safeTotal,
            roundCurrency((safeTotal * stripeEeaPercent) + stripeEeaFixedFee),
          )
        : 0.0;

    final double restaurantStripeFee;
    switch (stripeMode) {
      case StripeFeeModes.split50:
        restaurantStripeFee = roundCurrency(estimatedStripeFee * 0.5);
        break;
      case StripeFeeModes.restaurant:
        restaurantStripeFee = estimatedStripeFee;
        break;
      case StripeFeeModes.platform:
      default:
        restaurantStripeFee = 0.0;
        break;
    }

    final double commissionAmount;
    final double baseRestaurant;
    final double deliveryToRestaurant = rule.restaurantReceivesDeliveryFee ? safeDelivery : 0.0;
    if (mode == FeeShareModes.fullTotal) {
      commissionAmount = 0.0;
      baseRestaurant = safeTotal;
    } else if (normalizedPromo == 'openfood' && safeDiscount > 0) {
      commissionAmount = mode == FeeShareModes.commission
          ? roundCurrency((safeFoodGross * (percent / 100.0)) + fixed)
          : 0.0;
      baseRestaurant = math.max(0.0, safeFoodGross - commissionAmount) + deliveryToRestaurant;
    } else if (normalizedPromo == 'restaurant' && safeDiscount > 0) {
      commissionAmount = mode == FeeShareModes.commission
          ? roundCurrency((safeFoodGross * (percent / 100.0)) + fixed)
          : 0.0;
      baseRestaurant = math.max(0.0, safeFoodGross - commissionAmount - safeDiscount) + deliveryToRestaurant;
    } else {
      commissionAmount = mode == FeeShareModes.commission
          ? roundCurrency((safeFood * (percent / 100.0)) + fixed)
          : 0.0;
      baseRestaurant = math.max(0.0, safeFood - commissionAmount) + deliveryToRestaurant;
    }

    final restaurantTransferAmount = normalizedPromo == 'openfood'
        ? roundCurrency(math.max(0.0, baseRestaurant - restaurantStripeFee))
        : roundCurrency((baseRestaurant - restaurantStripeFee).clamp(0.0, safeTotal));
    final platformShareAmount = roundCurrency(safeTotal - restaurantTransferAmount);
    final driverDeliveryShare = (mode == FeeShareModes.fullTotal || rule.restaurantReceivesDeliveryFee)
        ? 0.0
        : (normalizedPromo == 'openfood'
            ? safeDelivery
            : roundCurrency(math.min(math.max(0.0, platformShareAmount), safeDelivery)));
    final openFoodNetShare = roundCurrency(platformShareAmount - driverDeliveryShare);

    return FeeShareBreakdown(
      totalAmount: safeTotal,
      foodAmount: safeFood,
      deliveryFee: safeDelivery,
      serviceFees: serviceFees,
      commissionAmount: commissionAmount,
      estimatedStripeFee: estimatedStripeFee,
      restaurantStripeFee: restaurantStripeFee,
      restaurantTransferAmount: restaurantTransferAmount,
      platformShareAmount: platformShareAmount,
      driverDeliveryShare: driverDeliveryShare,
      openFoodNetShare: openFoodNetShare,
    );
  }

  static String _fmtPercent(double value) {
    return value % 1 == 0
        ? '${value.toInt()} %'
        : '${value.toStringAsFixed(2).replaceAll('.', ',')} %';
  }

  static String describeRuleFr(RestaurantFeeShareRule rule) {
    final mode = RestaurantFeeShareRule.normalizeMode(rule.feeShareMode);
    final stripeMode = RestaurantFeeShareRule.normalizeStripeFeeMode(rule.stripeFeeMode);
    final percent = RestaurantFeeShareRule.sanitizePercent(rule.platformCommissionPercent);
    final fixed = RestaurantFeeShareRule.sanitizeFixed(rule.platformCommissionFixed);

    final String basePart;
    if (mode == FeeShareModes.fullTotal) {
      basePart = '100 % du total commande reversé au restaurant';
    } else if (mode == FeeShareModes.commission) {
      final restoPct = math.max(0.0, 100.0 - percent);
      final String openFoodPart;
      if (percent > 0 && fixed > 0) {
        openFoodPart = '${_fmtPercent(percent)} + ${fixed.toStringAsFixed(2).replaceAll('.', ',')} €';
      } else if (percent > 0) {
        openFoodPart = _fmtPercent(percent);
      } else if (fixed > 0) {
        openFoodPart = '${fixed.toStringAsFixed(2).replaceAll('.', ',')} €';
      } else {
        openFoodPart = '0 %';
      }
      basePart = 'Panier sans frais : ${_fmtPercent(restoPct)} Restaurateur / $openFoodPart OpenFood • Frais de service : 100 % OpenFood';
    } else {
      basePart = 'Panier sans frais : 100 % Restaurateur • Frais de service : 100 % OpenFood';
    }

    final String deliveryPart;
    if (mode == FeeShareModes.fullTotal) {
      deliveryPart = '';
    } else if (rule.restaurantReceivesDeliveryFee) {
      deliveryPart = ' • Livraison : 100 % Restaurateur';
    } else {
      deliveryPart = ' • Livraison : 100 % Livreur';
    }

    final String stripePart;
    switch (stripeMode) {
      case StripeFeeModes.split50:
        stripePart = ' • Frais Stripe partagés 50/50';
        break;
      case StripeFeeModes.restaurant:
        stripePart = ' • Frais Stripe à la charge du restaurant';
        break;
      case StripeFeeModes.platform:
      default:
        stripePart = ' • Frais Stripe pris en charge par OpenFood';
        break;
    }

    return '$basePart$deliveryPart$stripePart';
  }
}
