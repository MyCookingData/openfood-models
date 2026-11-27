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
  final String feeShareMode;
  final double platformCommissionPercent;
  final double platformCommissionFixed;
  final String stripeFeeMode;
  final bool restaurantReceivesDeliveryFee;

  const RestaurantFeeShareRule({
    this.feeShareMode = FeeShareModes.foodOnly,
    this.platformCommissionPercent = 0.0,
    this.platformCommissionFixed = 0.0,
    this.stripeFeeMode = StripeFeeModes.platform,
    this.restaurantReceivesDeliveryFee = false,
  });

  static String normalizeMode(String? raw) {
    final cleaned = raw?.trim() ?? '';
    if (FeeShareModes.all.contains(cleaned)) return cleaned;
    return FeeShareModes.foodOnly;
  }

  static String normalizeStripeFeeMode(String? raw) {
    final cleaned = raw?.trim() ?? '';
    if (StripeFeeModes.all.contains(cleaned)) return cleaned;
    return StripeFeeModes.platform;
  }

  static double sanitizePercent(num? raw) {
    if (raw == null || raw.isNaN || raw.isInfinite) return 0.0;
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
  final double commissionAmount;
  final double estimatedStripeFee;
  final double restaurantStripeFee;
  final double restaurantTransferAmount;
  final double platformShareAmount;

  const FeeShareBreakdown({
    required this.totalAmount,
    required this.foodAmount,
    required this.deliveryFee,
    required this.commissionAmount,
    required this.estimatedStripeFee,
    required this.restaurantStripeFee,
    required this.restaurantTransferAmount,
    required this.platformShareAmount,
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
    required RestaurantFeeShareRule rule,
  }) {
    final safeTotal = roundCurrency(math.max(0.0, totalAmount));
    if (safeTotal <= 0) {
      return const FeeShareBreakdown(
        totalAmount: 0.0,
        foodAmount: 0.0,
        deliveryFee: 0.0,
        commissionAmount: 0.0,
        estimatedStripeFee: 0.0,
        restaurantStripeFee: 0.0,
        restaurantTransferAmount: 0.0,
        platformShareAmount: 0.0,
      );
    }

    final safeFood = roundCurrency(foodAmount.clamp(0.0, safeTotal));
    final safeDelivery = roundCurrency(math.max(0.0, deliveryFee));

    final mode = RestaurantFeeShareRule.normalizeMode(rule.feeShareMode);
    final stripeMode = RestaurantFeeShareRule.normalizeStripeFeeMode(rule.stripeFeeMode);
    final percent = RestaurantFeeShareRule.sanitizePercent(rule.platformCommissionPercent);
    final fixed = RestaurantFeeShareRule.sanitizeFixed(rule.platformCommissionFixed);

    final estimatedStripeFee = math.min(
      safeTotal,
      roundCurrency((safeTotal * stripeEeaPercent) + stripeEeaFixedFee),
    );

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
    if (mode == FeeShareModes.fullTotal) {
      commissionAmount = 0.0;
      baseRestaurant = safeTotal;
    } else {
      commissionAmount = mode == FeeShareModes.commission
          ? roundCurrency((safeFood * (percent / 100.0)) + fixed)
          : 0.0;
      baseRestaurant = safeFood - commissionAmount + (rule.restaurantReceivesDeliveryFee ? safeDelivery : 0.0);
    }

    final restaurantTransferAmount = roundCurrency(
      (baseRestaurant - restaurantStripeFee).clamp(0.0, safeTotal),
    );
    final platformShareAmount = roundCurrency(safeTotal - restaurantTransferAmount);

    return FeeShareBreakdown(
      totalAmount: safeTotal,
      foodAmount: safeFood,
      deliveryFee: safeDelivery,
      commissionAmount: commissionAmount,
      estimatedStripeFee: estimatedStripeFee,
      restaurantStripeFee: restaurantStripeFee,
      restaurantTransferAmount: restaurantTransferAmount,
      platformShareAmount: platformShareAmount,
    );
  }

  static String describeRuleFr(RestaurantFeeShareRule rule) {
    final mode = RestaurantFeeShareRule.normalizeMode(rule.feeShareMode);
    final stripeMode = RestaurantFeeShareRule.normalizeStripeFeeMode(rule.stripeFeeMode);
    final percent = RestaurantFeeShareRule.sanitizePercent(rule.platformCommissionPercent);
    final fixed = RestaurantFeeShareRule.sanitizeFixed(rule.platformCommissionFixed);

    final String basePart;
    if (mode == FeeShareModes.fullTotal) {
      basePart = '100 % du total commande';
    } else if (mode == FeeShareModes.commission) {
      final parts = <String>[];
      if (percent > 0) {
        final pctStr = percent % 1 == 0
            ? percent.toInt().toString()
            : percent.toStringAsFixed(2).replaceAll('.', ',');
        parts.add('$pctStr %');
      }
      if (fixed > 0) {
        parts.add('${fixed.toStringAsFixed(2).replaceAll('.', ',')} €');
      }
      final commStr = parts.isEmpty ? '0 %' : parts.join(' + ');
      basePart = 'Part plats moins commission OpenFood ($commStr)';
    } else {
      basePart = 'Part plats standard (frais conservés par OpenFood)';
    }

    final String deliveryPart = (mode != FeeShareModes.fullTotal && rule.restaurantReceivesDeliveryFee)
        ? ' • + frais de livraison reversés'
        : '';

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
