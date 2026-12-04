import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryDistanceTier {
  final double upToKm;
  final double pricePerKm;

  const DeliveryDistanceTier({
    required this.upToKm,
    required this.pricePerKm,
  });

  DeliveryDistanceTier copyWith({
    double? upToKm,
    double? pricePerKm,
  }) {
    return DeliveryDistanceTier(
      upToKm: upToKm ?? this.upToKm,
      pricePerKm: pricePerKm ?? this.pricePerKm,
    );
  }

  Map<String, dynamic> toJson() => {
        'upToKm': DeliveryPricingModel.roundCurrency(math.max(0.0, upToKm)),
        'pricePerKm': DeliveryPricingModel.roundCurrency(math.max(0.0, pricePerKm)),
      };

  factory DeliveryDistanceTier.fromJson(Map<String, dynamic> json) {
    return DeliveryDistanceTier(
      upToKm: math.max(0.0, _parseDouble(json['upToKm']) ?? 0.0),
      pricePerKm: math.max(0.0, _parseDouble(json['pricePerKm']) ?? 0.0),
    );
  }
}

double? _parseDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) {
    final d = raw.toDouble();
    return (d.isNaN || d.isInfinite) ? null : d;
  }
  if (raw is String) {
    return double.tryParse(raw.replaceAll(',', '.').trim());
  }
  return null;
}

class DeliveryPricingModel {
  static const String collectionName = 'settings';
  static const String documentId = 'delivery_pricing';

  static const DeliveryPricingModel defaultConfig = DeliveryPricingModel();

  final double baseFee;
  final double baseDistanceKm;
  final List<DeliveryDistanceTier> tiers;
  final double maxDeliveryDistanceKm;
  final double? maxDeliveryFee;
  final double? globalFreeDeliveryThreshold;

  final bool smallOrderFeeEnabled;
  final double smallOrderThreshold;
  final double smallOrderFeeAmount;

  final double serviceFeePercent;

  final bool surgeEnabled;
  final double surgeFixedAmount;
  final double surgeMultiplier;
  final String surgeLabel;

  final DateTime? updatedAt;
  final String? updatedBy;

  const DeliveryPricingModel({
    this.baseFee = 2.50,
    this.baseDistanceKm = 2.0,
    this.tiers = const [
      DeliveryDistanceTier(upToKm: 5.0, pricePerKm: 0.80),
      DeliveryDistanceTier(upToKm: 10.0, pricePerKm: 0.70),
      DeliveryDistanceTier(upToKm: 14.0, pricePerKm: 0.60),
    ],
    this.maxDeliveryDistanceKm = 14.0,
    this.maxDeliveryFee,
    this.globalFreeDeliveryThreshold,
    this.smallOrderFeeEnabled = true,
    this.smallOrderThreshold = 15.0,
    this.smallOrderFeeAmount = 2.0,
    this.serviceFeePercent = 5.0,
    this.surgeEnabled = false,
    this.surgeFixedAmount = 0.0,
    this.surgeMultiplier = 1.0,
    this.surgeLabel = 'Forte demande',
    this.updatedAt,
    this.updatedBy,
  });

  static double roundCurrency(double value) => (value * 100).round() / 100.0;

  List<DeliveryDistanceTier> get sortedTiers {
    final list = tiers
        .where((t) => t.upToKm > 0 && t.pricePerKm >= 0)
        .map((t) => DeliveryDistanceTier(
              upToKm: roundCurrency(t.upToKm),
              pricePerKm: roundCurrency(t.pricePerKm),
            ))
        .toList();
    list.sort((a, b) => a.upToKm.compareTo(b.upToKm));
    return list;
  }

  /// Calcule les frais de livraison (€). Retourne -1.0 si la distance dépasse [maxDeliveryDistanceKm].
  double calculateDeliveryFee(
    double distanceKm, {
    bool isClickAndCollect = false,
    double? subtotalAmount,
    double? restaurantFreeDeliveryThreshold,
  }) {
    if (isClickAndCollect) return 0.0;

    if (subtotalAmount != null) {
      if (restaurantFreeDeliveryThreshold != null &&
          restaurantFreeDeliveryThreshold > 0 &&
          subtotalAmount >= restaurantFreeDeliveryThreshold) {
        return 0.0;
      }
      if (globalFreeDeliveryThreshold != null &&
          globalFreeDeliveryThreshold! > 0 &&
          subtotalAmount >= globalFreeDeliveryThreshold!) {
        return 0.0;
      }
    }

    final safeDistance = distanceKm.isNaN || distanceKm.isInfinite ? 0.0 : math.max(0.0, distanceKm);
    final safeMaxDistance = math.max(0.0, maxDeliveryDistanceKm);
    if (safeDistance > safeMaxDistance) {
      return -1.0;
    }

    final safeBaseDistance = math.max(0.0, baseDistanceKm);
    double fee = math.max(0.0, baseFee);

    if (safeDistance > safeBaseDistance) {
      double cursor = safeBaseDistance;
      final orderedTiers = sortedTiers;
      for (final tier in orderedTiers) {
        if (tier.upToKm <= cursor) continue;
        final upper = math.min(safeDistance, math.min(tier.upToKm, safeMaxDistance));
        if (upper > cursor) {
          fee += (upper - cursor) * math.max(0.0, tier.pricePerKm);
          cursor = upper;
        }
        if (cursor >= safeDistance) break;
      }

      if (safeDistance > cursor && orderedTiers.isNotEmpty) {
        fee += (safeDistance - cursor) * math.max(0.0, orderedTiers.last.pricePerKm);
      }
    }

    if (surgeEnabled) {
      final mult = math.max(1.0, surgeMultiplier);
      final fixed = math.max(0.0, surgeFixedAmount);
      fee = (fee * mult) + fixed;
    }

    if (maxDeliveryFee != null && maxDeliveryFee! > 0 && fee > maxDeliveryFee!) {
      fee = maxDeliveryFee!;
    }

    return roundCurrency(math.max(0.0, fee));
  }

  /// Calcule les frais petite commande (€).
  double calculateSmallOrderFee({
    required double subtotalAmount,
    required bool isClickAndCollect,
    required bool hasItems,
  }) {
    if (!smallOrderFeeEnabled ||
        isClickAndCollect ||
        !hasItems ||
        smallOrderThreshold <= 0 ||
        smallOrderFeeAmount <= 0 ||
        subtotalAmount >= smallOrderThreshold) {
      return 0.0;
    }
    return roundCurrency(smallOrderFeeAmount);
  }

  /// Calcule les frais de service (%) sur la base fournie.
  double calculateServiceFee(double baseAmount) {
    if (baseAmount <= 0 || serviceFeePercent <= 0) return 0.0;
    return roundCurrency(baseAmount * (serviceFeePercent / 100.0));
  }

  Map<String, dynamic> toJson() {
    final cleanMaxFee = (maxDeliveryFee != null && maxDeliveryFee! > 0)
        ? roundCurrency(maxDeliveryFee!)
        : null;
    final cleanFreeThreshold =
        (globalFreeDeliveryThreshold != null && globalFreeDeliveryThreshold! > 0)
            ? roundCurrency(globalFreeDeliveryThreshold!)
            : null;
    return {
      'baseFee': roundCurrency(math.max(0.0, baseFee)),
      'baseDistanceKm': roundCurrency(math.max(0.0, baseDistanceKm)),
      'tiers': sortedTiers.map((t) => t.toJson()).toList(),
      'maxDeliveryDistanceKm': roundCurrency(math.max(0.0, maxDeliveryDistanceKm)),
      'maxDeliveryFee': cleanMaxFee,
      'globalFreeDeliveryThreshold': cleanFreeThreshold,
      'smallOrderFeeEnabled': smallOrderFeeEnabled,
      'smallOrderThreshold': roundCurrency(math.max(0.0, smallOrderThreshold)),
      'smallOrderFeeAmount': roundCurrency(math.max(0.0, smallOrderFeeAmount)),
      'serviceFeePercent': roundCurrency(math.max(0.0, serviceFeePercent)),
      'surgeEnabled': surgeEnabled,
      'surgeFixedAmount': roundCurrency(math.max(0.0, surgeFixedAmount)),
      'surgeMultiplier': roundCurrency(math.max(1.0, surgeMultiplier)),
      'surgeLabel': surgeLabel.trim().isNotEmpty ? surgeLabel.trim() : 'Forte demande',
      'updatedAt': updatedAt?.toIso8601String(),
      'updatedBy': updatedBy,
    };
  }

  factory DeliveryPricingModel.fromJson(Map<String, dynamic> json) {
    List<DeliveryDistanceTier> parsedTiers = defaultConfig.tiers;
    final rawTiers = json['tiers'];
    if (rawTiers is List) {
      parsedTiers = rawTiers
          .whereType<Map>()
          .map((e) => DeliveryDistanceTier.fromJson(Map<String, dynamic>.from(e)))
          .where((t) => t.upToKm > 0)
          .toList()
        ..sort((a, b) => a.upToKm.compareTo(b.upToKm));
    }

    DateTime? parsedUpdatedAt;
    final rawUpdated = json['updatedAt'];
    if (rawUpdated is Timestamp) {
      parsedUpdatedAt = rawUpdated.toDate();
    } else if (rawUpdated is String && rawUpdated.isNotEmpty) {
      parsedUpdatedAt = DateTime.tryParse(rawUpdated);
    }

    final parsedMaxFee = _parseDouble(json['maxDeliveryFee']);
    final parsedFreeThresh = _parseDouble(json['globalFreeDeliveryThreshold']);

    return DeliveryPricingModel(
      baseFee: math.max(0.0, _parseDouble(json['baseFee']) ?? defaultConfig.baseFee),
      baseDistanceKm: math.max(0.0, _parseDouble(json['baseDistanceKm']) ?? defaultConfig.baseDistanceKm),
      tiers: parsedTiers,
      maxDeliveryDistanceKm: math.max(
        0.0,
        _parseDouble(json['maxDeliveryDistanceKm']) ?? defaultConfig.maxDeliveryDistanceKm,
      ),
      maxDeliveryFee: (parsedMaxFee != null && parsedMaxFee > 0) ? parsedMaxFee : null,
      globalFreeDeliveryThreshold: (parsedFreeThresh != null && parsedFreeThresh > 0) ? parsedFreeThresh : null,
      smallOrderFeeEnabled: json['smallOrderFeeEnabled'] is bool
          ? json['smallOrderFeeEnabled'] as bool
          : defaultConfig.smallOrderFeeEnabled,
      smallOrderThreshold: math.max(
        0.0,
        _parseDouble(json['smallOrderThreshold']) ?? defaultConfig.smallOrderThreshold,
      ),
      smallOrderFeeAmount: math.max(
        0.0,
        _parseDouble(json['smallOrderFeeAmount']) ?? defaultConfig.smallOrderFeeAmount,
      ),
      serviceFeePercent: math.max(
        0.0,
        _parseDouble(json['serviceFeePercent']) ?? defaultConfig.serviceFeePercent,
      ),
      surgeEnabled: json['surgeEnabled'] == true,
      surgeFixedAmount: math.max(
        0.0,
        _parseDouble(json['surgeFixedAmount']) ?? defaultConfig.surgeFixedAmount,
      ),
      surgeMultiplier: math.max(
        1.0,
        _parseDouble(json['surgeMultiplier']) ?? defaultConfig.surgeMultiplier,
      ),
      surgeLabel: (json['surgeLabel']?.toString().trim().isNotEmpty == true)
          ? json['surgeLabel'].toString().trim()
          : defaultConfig.surgeLabel,
      updatedAt: parsedUpdatedAt,
      updatedBy: json['updatedBy']?.toString(),
    );
  }
}
