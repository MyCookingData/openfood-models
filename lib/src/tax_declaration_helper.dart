import 'dart:math' as math;
import 'driver_payout_helper.dart';
import 'order_model.dart';
import 'restaurant_fee_share_helper.dart';
import 'restaurant_model.dart';

/// Fiscal territory determining applicable VAT rates.
enum TaxTerritory {
  dromMartiniqueGuadeloupeReunion,
  franceMetropolitaine,
  guyaneMayotte,
  franchiseEnBase,
}

extension TaxTerritoryInfo on TaxTerritory {
  String get labelFr {
    switch (this) {
      case TaxTerritory.dromMartiniqueGuadeloupeReunion:
        return 'Martinique / Guadeloupe / Réunion (TVA 2,1 % / 8,5 %)';
      case TaxTerritory.franceMetropolitaine:
        return 'France Métropolitaine (TVA 10 % / 20 %)';
      case TaxTerritory.guyaneMayotte:
        return 'Guyane / Mayotte (Exonéré TVA — 0 %)';
      case TaxTerritory.franchiseEnBase:
        return 'Franchise en base de TVA (Art. 293 B CGI — 0 %)';
    }
  }

  String get shortLabelFr {
    switch (this) {
      case TaxTerritory.dromMartiniqueGuadeloupeReunion:
        return 'DROM 8,5 %';
      case TaxTerritory.franceMetropolitaine:
        return 'Métropole 20 %';
      case TaxTerritory.guyaneMayotte:
        return 'Guyane/Mayotte 0 %';
      case TaxTerritory.franchiseEnBase:
        return 'Franchise 0 %';
    }
  }

  double get standardVatRate {
    switch (this) {
      case TaxTerritory.dromMartiniqueGuadeloupeReunion:
        return 8.5;
      case TaxTerritory.franceMetropolitaine:
        return 20.0;
      case TaxTerritory.guyaneMayotte:
      case TaxTerritory.franchiseEnBase:
        return 0.0;
    }
  }

  double get defaultFoodVatRate {
    switch (this) {
      case TaxTerritory.dromMartiniqueGuadeloupeReunion:
        return 2.1;
      case TaxTerritory.franceMetropolitaine:
        return 10.0;
      case TaxTerritory.guyaneMayotte:
      case TaxTerritory.franchiseEnBase:
        return 0.0;
    }
  }

  bool get isVatExempt =>
      this == TaxTerritory.guyaneMayotte || this == TaxTerritory.franchiseEnBase;
}

/// Restaurant's French tax & social regime.
enum RestaurantTaxRegime {
  reelAssujettiTva,
  franchiseBaseTva,
  microEntrepriseVente,
  microEntrepriseService,
}

extension RestaurantTaxRegimeInfo on RestaurantTaxRegime {
  String get labelFr {
    switch (this) {
      case RestaurantTaxRegime.reelAssujettiTva:
        return 'Assujetti TVA (Société / EI au Réel — CA3 / CA12)';
      case RestaurantTaxRegime.franchiseBaseTva:
        return 'Franchise en base de TVA (Art. 293 B CGI — 0 % TVA)';
      case RestaurantTaxRegime.microEntrepriseVente:
        return 'Micro-entreprise — Vente / Restauration (URSSAF 12,3 %)';
      case RestaurantTaxRegime.microEntrepriseService:
        return 'Micro-entreprise — Prestations commerciales (URSSAF 21,2 %)';
    }
  }

  bool get isVatLiable => this == RestaurantTaxRegime.reelAssujettiTva;

  bool get isMicro =>
      this == RestaurantTaxRegime.microEntrepriseVente ||
      this == RestaurantTaxRegime.microEntrepriseService;

  double get urssafRatePercent {
    switch (this) {
      case RestaurantTaxRegime.microEntrepriseVente:
        return 12.3;
      case RestaurantTaxRegime.microEntrepriseService:
        return 21.2;
      case RestaurantTaxRegime.reelAssujettiTva:
      case RestaurantTaxRegime.franchiseBaseTva:
        return 0.0;
    }
  }

  double get versementLiberatoirePercent {
    switch (this) {
      case RestaurantTaxRegime.microEntrepriseVente:
        return 1.0;
      case RestaurantTaxRegime.microEntrepriseService:
        return 1.7;
      case RestaurantTaxRegime.reelAssujettiTva:
      case RestaurantTaxRegime.franchiseBaseTva:
        return 0.0;
    }
  }
}

/// Accounting treatment for delivery fees on the platform (OpenFood) side.
enum PlatformDeliveryTaxMode {
  mandatePassThrough,
  platformResold,
}

extension PlatformDeliveryTaxModeInfo on PlatformDeliveryTaxMode {
  String get labelFr {
    switch (this) {
      case PlatformDeliveryTaxMode.mandatePassThrough:
        return 'Mandat / Débours livraison (100 % livreur — Hors CA OpenFood)';
      case PlatformDeliveryTaxMode.platformResold:
        return 'Livraison refacturée par OpenFood (incluse dans le CA & TVA OpenFood)';
    }
  }
}

/// Aggregated VAT breakdown row for one VAT rate bucket.
class VatRateBreakdownRow {
  final double vatRate;
  final double baseHt;
  final double vatAmount;
  final double totalTtc;
  final int itemsCount;

  const VatRateBreakdownRow({
    required this.vatRate,
    required this.baseHt,
    required this.vatAmount,
    required this.totalTtc,
    required this.itemsCount,
  });
}

/// Per-order computed tax & fee-split figures.
class OrderTaxLine {
  final OrderModel order;
  final DateTime effectiveDate;
  final String feeShareMode;
  final double foodGrossTtc;
  final double discountAmount;
  final double foodNetTtc;
  final double foodNetHt;
  final double foodVatAmount;
  final double deliveryFeeTtc;
  final double restaurantDeliveryTtc;
  final double serviceFeesTtc;
  final double platformServiceFeesTtc;
  final double restaurantTransferAmount;
  final double platformShareAmount;
  final double commissionTtc;
  final double commissionHt;
  final double commissionVat;
  final double serviceFeesHt;
  final double serviceFeesVat;
  final double driverPayout;
  final double estimatedStripeFee;
  final Map<double, double> vatTtcByRate;
  final Map<double, int> itemCountByRate;

  const OrderTaxLine({
    required this.order,
    required this.effectiveDate,
    required this.feeShareMode,
    required this.foodGrossTtc,
    required this.discountAmount,
    required this.foodNetTtc,
    required this.foodNetHt,
    required this.foodVatAmount,
    required this.deliveryFeeTtc,
    required this.restaurantDeliveryTtc,
    required this.serviceFeesTtc,
    required this.platformServiceFeesTtc,
    required this.restaurantTransferAmount,
    required this.platformShareAmount,
    required this.commissionTtc,
    required this.commissionHt,
    required this.commissionVat,
    required this.serviceFeesHt,
    required this.serviceFeesVat,
    required this.driverPayout,
    required this.estimatedStripeFee,
    required this.vatTtcByRate,
    required this.itemCountByRate,
  });
}

/// Restaurant-level tax summary for declarations (CA3 / CA12 / Micro URSSAF / DAC7).
class RestaurantTaxSummary {
  final String restaurantId;
  final String restaurantName;
  final int ordersCount;
  final int cancelledOrdersCount;
  final double foodGrossTtc;
  final double discountTotal;
  final double foodNetTtc;
  final double restaurantDeliveryTtc;
  final double taxableSalesTtc;
  final double taxableSalesHt;
  final double collectedVatTotal;
  final List<VatRateBreakdownRow> vatBreakdown;
  final double commissionTtc;
  final double commissionHt;
  final double deductibleCommissionVat;
  final double netVatDue;
  final double netTransferredStripe;
  final double estimatedUrssaf;
  final double estimatedVersementLiberatoire;
  final double totalEstimatedMicroTaxes;
  final List<OrderTaxLine> orderLines;

  const RestaurantTaxSummary({
    required this.restaurantId,
    required this.restaurantName,
    required this.ordersCount,
    required this.cancelledOrdersCount,
    required this.foodGrossTtc,
    required this.discountTotal,
    required this.foodNetTtc,
    required this.restaurantDeliveryTtc,
    required this.taxableSalesTtc,
    required this.taxableSalesHt,
    required this.collectedVatTotal,
    required this.vatBreakdown,
    required this.commissionTtc,
    required this.commissionHt,
    required this.deductibleCommissionVat,
    required this.netVatDue,
    required this.netTransferredStripe,
    required this.estimatedUrssaf,
    required this.estimatedVersementLiberatoire,
    required this.totalEstimatedMicroTaxes,
    required this.orderLines,
  });
}

/// Platform-level (OpenFood) tax summary across all restaurants and orders.
class PlatformTaxSummary {
  final int ordersCount;
  final int cancelledOrdersCount;
  final int restaurantsCount;
  final int activeDriversCount;
  final double totalGmvTtc;
  final double totalRestaurantTransfers;
  final double totalDriverPayouts;
  final double totalCommissionTtc;
  final double totalCommissionHt;
  final double totalCommissionVat;
  final double totalServiceFeesTtc;
  final double totalServiceFeesHt;
  final double totalServiceFeesVat;
  final double includedDeliveryTtc;
  final double includedDeliveryHt;
  final double includedDeliveryVat;
  final double openFoodRevenueTtc;
  final double openFoodRevenueHt;
  final double openFoodCollectedVat;
  final double estimatedStripeFees;
  final double openFoodNetAfterStripe;
  final double totalFoodSalesTtc;
  final double totalFoodSalesHt;
  final double totalFoodVat;
  final List<VatRateBreakdownRow> foodVatBreakdown;
  final List<RestaurantTaxSummary> restaurantSummaries;
  final List<OrderTaxLine> orderLines;

  const PlatformTaxSummary({
    required this.ordersCount,
    required this.cancelledOrdersCount,
    required this.restaurantsCount,
    required this.activeDriversCount,
    required this.totalGmvTtc,
    required this.totalRestaurantTransfers,
    required this.totalDriverPayouts,
    required this.totalCommissionTtc,
    required this.totalCommissionHt,
    required this.totalCommissionVat,
    required this.totalServiceFeesTtc,
    required this.totalServiceFeesHt,
    required this.totalServiceFeesVat,
    required this.includedDeliveryTtc,
    required this.includedDeliveryHt,
    required this.includedDeliveryVat,
    required this.openFoodRevenueTtc,
    required this.openFoodRevenueHt,
    required this.openFoodCollectedVat,
    required this.estimatedStripeFees,
    required this.openFoodNetAfterStripe,
    required this.totalFoodSalesTtc,
    required this.totalFoodSalesHt,
    required this.totalFoodVat,
    required this.foodVatBreakdown,
    required this.restaurantSummaries,
    required this.orderLines,
  });
}

/// Shared tax calculation engine & CSV exporter for OpenFood Admin and Restaurateur portals.
class TaxDeclarationHelper {
  static double roundCurrency(double value) => (value * 100).round() / 100.0;

  static double extractHtFromTtc(double ttc, double vatRate) {
    final safeTtc = roundCurrency(ttc);
    if (vatRate <= 0 || vatRate.isNaN || vatRate.isInfinite) {
      return safeTtc;
    }
    return roundCurrency(safeTtc / (1.0 + vatRate / 100.0));
  }

  static double extractVatFromTtc(double ttc, double vatRate) {
    final safeTtc = roundCurrency(ttc);
    return roundCurrency(safeTtc - extractHtFromTtc(safeTtc, vatRate));
  }

  static DateTime effectiveTaxDate(OrderModel order) =>
      order.deliveredAt ?? order.createdAt;

  /// Only delivered orders count by default; optionally include confirmed/in-transit orders.
  /// Pending (0) and cancelled (4) orders never enter tax declarations.
  static bool isEligibleOrder(OrderModel order, {bool includeInProgress = false}) {
    if (order.status == 3) return true;
    if (includeInProgress && (order.status == 1 || order.status == 2)) return true;
    return false;
  }

  static double? _parseNumeric(dynamic raw) {
    if (raw is num) {
      final d = raw.toDouble();
      return (d.isNaN || d.isInfinite) ? null : d;
    }
    if (raw is String) {
      return double.tryParse(raw.replaceAll(',', '.').trim());
    }
    return null;
  }

  static OrderTaxLine computeOrderLine(
    OrderModel order, {
    RestaurantFeeShareRule rule = const RestaurantFeeShareRule(),
    TaxTerritory territory = TaxTerritory.dromMartiniqueGuadeloupeReunion,
    bool platformChargesVat = true,
  }) {
    final Map<double, double> rawTtcByRate = {};
    final Map<double, int> itemCountByRate = {};
    double rawItemsTtc = 0.0;

    for (final item in order.items) {
      final int qty = math.max(1, (_parseNumeric(item['quantity']) ?? 1).round());
      final double? parsedVat = _parseNumeric(item['vatRate']);
      final double vatRate = (parsedVat == null || parsedVat < 0)
          ? territory.defaultFoodVatRate
          : roundCurrency(parsedVat);

      double? unitTtc = _parseNumeric(item['price']);
      final double? unitHt = _parseNumeric(item['priceHT']);
      if ((unitTtc == null || unitTtc <= 0) && unitHt != null && unitHt > 0) {
        unitTtc = unitHt * (1.0 + vatRate / 100.0);
      }
      final double lineTtc = roundCurrency(math.max(0.0, (unitTtc ?? 0.0) * qty));
      rawItemsTtc = roundCurrency(rawItemsTtc + lineTtc);
      rawTtcByRate[vatRate] = roundCurrency((rawTtcByRate[vatRate] ?? 0.0) + lineTtc);
      itemCountByRate[vatRate] = (itemCountByRate[vatRate] ?? 0) + qty;
    }

    final double foodGrossTtc;
    if (order.subtotalAmount != null && order.subtotalAmount! > 0) {
      foodGrossTtc = roundCurrency(order.subtotalAmount!);
    } else if (rawItemsTtc > 0) {
      foodGrossTtc = roundCurrency(rawItemsTtc);
    } else {
      foodGrossTtc = roundCurrency(
        math.max(
          0.0,
          order.totalAmount -
              (order.deliveryFee ?? 0.0) -
              (order.managementFee ?? 0.0) -
              (order.smallOrderFee ?? 0.0),
        ),
      );
    }

    final bool isDeliveryPromo = order.promoTarget == 'delivery_fee';
    final String effectivePromoFundedBy = isDeliveryPromo
        ? 'openfood'
        : ((order.promoFundedBy == 'openfood' || order.promoFundedBy == 'restaurant')
            ? order.promoFundedBy!
            : 'shared');
    final double rawDiscountAmount = roundCurrency(math.max(0.0, order.discountAmount ?? 0.0));
    final double discountAmount = isDeliveryPromo
        ? 0.0
        : roundCurrency(math.min(foodGrossTtc, rawDiscountAmount));
    final double foodNetTtc = roundCurrency(math.max(0.0, foodGrossTtc - discountAmount));

    final Map<double, double> vatTtcByRate = {};
    if (foodNetTtc > 0) {
      if (rawItemsTtc > 0 && rawTtcByRate.isNotEmpty) {
        double allocatedSum = 0.0;
        double largestRate = rawTtcByRate.keys.first;
        double largestRaw = -1.0;

        for (final entry in rawTtcByRate.entries) {
          final double scaled = roundCurrency(foodNetTtc * (entry.value / rawItemsTtc));
          vatTtcByRate[entry.key] = scaled;
          allocatedSum = roundCurrency(allocatedSum + scaled);
          if (entry.value > largestRaw) {
            largestRaw = entry.value;
            largestRate = entry.key;
          }
        }
        final double diff = roundCurrency(foodNetTtc - allocatedSum);
        if (diff.abs() >= 0.01) {
          vatTtcByRate[largestRate] = roundCurrency(
            math.max(0.0, (vatTtcByRate[largestRate] ?? 0.0) + diff),
          );
        }
      } else {
        vatTtcByRate[territory.defaultFoodVatRate] = foodNetTtc;
        itemCountByRate[territory.defaultFoodVatRate] = math.max(1, order.items.length);
      }
    }

    double foodNetHt = 0.0;
    if (territory.isVatExempt) {
      foodNetHt = foodNetTtc;
    } else {
      for (final entry in vatTtcByRate.entries) {
        foodNetHt = roundCurrency(foodNetHt + extractHtFromTtc(entry.value, entry.key));
      }
    }
    final double foodVatAmount = roundCurrency(foodNetTtc - foodNetHt);

    final double deliveryFeeTtc;
    final double serviceFeesTtc;
    if (order.deliveryFee != null) {
      deliveryFeeTtc = roundCurrency(math.max(0.0, order.deliveryFee!));
      if (order.managementFee != null || order.smallOrderFee != null) {
        serviceFeesTtc = roundCurrency(
          math.max(0.0, (order.managementFee ?? 0.0) + (order.smallOrderFee ?? 0.0)),
        );
      } else {
        serviceFeesTtc = roundCurrency(math.max(0.0, order.totalAmount - foodNetTtc - deliveryFeeTtc));
      }
    } else if (order.managementFee != null || order.smallOrderFee != null) {
      serviceFeesTtc = roundCurrency(
        math.max(0.0, (order.managementFee ?? 0.0) + (order.smallOrderFee ?? 0.0)),
      );
      deliveryFeeTtc = roundCurrency(math.max(0.0, order.totalAmount - foodNetTtc - serviceFeesTtc));
    } else {
      final double nonFoodRemainder = roundCurrency(math.max(0.0, order.totalAmount - foodNetTtc));
      final bool hasDriver = order.driverId?.trim().isNotEmpty == true;
      final bool isDelivery = hasDriver ||
          (order.deliveryAddress != null &&
              order.deliveryAddress!.trim().isNotEmpty &&
              order.deliveryAddress!.trim().toLowerCase() != 'à emporter');
      if (isDelivery) {
        final double inferredSmallOrder = (foodNetTtc > 0 && foodNetTtc < 15.0 && nonFoodRemainder >= 4.50) ? 2.00 : 0.0;
        final double remainingAfterSmall = roundCurrency(math.max(0.0, nonFoodRemainder - inferredSmallOrder));
        final double inferredMgmt = roundCurrency(math.min(remainingAfterSmall, foodNetTtc * 0.05));
        deliveryFeeTtc = roundCurrency(math.max(0.0, remainingAfterSmall - inferredMgmt));
      } else {
        deliveryFeeTtc = 0.0;
      }
      serviceFeesTtc = roundCurrency(math.max(0.0, order.totalAmount - foodNetTtc - deliveryFeeTtc));
    }

    final breakdown = RestaurantFeeShareHelper.calculateBreakdown(
      totalAmount: order.totalAmount,
      foodAmount: foodNetTtc,
      deliveryFee: deliveryFeeTtc,
      foodGrossAmount: foodGrossTtc,
      discountAmount: rawDiscountAmount,
      promoFundedBy: effectivePromoFundedBy,
      rule: rule,
    );

    final String effectiveMode;
    final double restaurantTransferAmount;
    final double platformShareAmount;
    final double commissionTtc;
    final double restaurantDeliveryTtc;
    final double platformServiceFeesTtc;
    final double openFoodPromoSubsidy =
        effectivePromoFundedBy == 'openfood' ? rawDiscountAmount : 0.0;

    if (order.restaurantAmount != null) {
      restaurantTransferAmount = roundCurrency(math.max(0.0, order.restaurantAmount!));
      platformShareAmount = order.platformShareAmount != null
          ? roundCurrency(order.platformShareAmount!)
          : roundCurrency(order.totalAmount - restaurantTransferAmount);
      effectiveMode = (order.feeShareMode != null && FeeShareModes.all.contains(order.feeShareMode))
          ? order.feeShareMode!
          : rule.feeShareMode;

      if (effectiveMode == FeeShareModes.fullTotal) {
        commissionTtc = 0.0;
        restaurantDeliveryTtc = deliveryFeeTtc;
        platformServiceFeesTtc = 0.0;
      } else if (effectiveMode == FeeShareModes.foodOnly) {
        commissionTtc = 0.0;
        restaurantDeliveryTtc = rule.restaurantReceivesDeliveryFee ? deliveryFeeTtc : 0.0;
        platformServiceFeesTtc = roundCurrency(serviceFeesTtc - openFoodPromoSubsidy);
      } else {
        restaurantDeliveryTtc = rule.restaurantReceivesDeliveryFee ? deliveryFeeTtc : 0.0;
        final double promoFoodBase =
            effectivePromoFundedBy == 'openfood' ? foodGrossTtc : foodNetTtc;
        commissionTtc = roundCurrency(
          math.max(
            0.0,
            promoFoodBase + restaurantDeliveryTtc - restaurantTransferAmount - breakdown.restaurantStripeFee,
          ),
        );
        platformServiceFeesTtc = roundCurrency(serviceFeesTtc - openFoodPromoSubsidy);
      }
    } else {
      effectiveMode = rule.feeShareMode;
      restaurantTransferAmount = breakdown.restaurantTransferAmount;
      platformShareAmount = breakdown.platformShareAmount;
      commissionTtc = breakdown.commissionAmount;
      restaurantDeliveryTtc = (effectiveMode == FeeShareModes.fullTotal || rule.restaurantReceivesDeliveryFee)
          ? deliveryFeeTtc
          : 0.0;
      platformServiceFeesTtc = effectiveMode == FeeShareModes.fullTotal
          ? 0.0
          : roundCurrency(serviceFeesTtc - openFoodPromoSubsidy);
    }

    final double driverPayout = (order.driverId != null && order.driverId!.trim().isNotEmpty)
        ? DriverPayoutHelper.resolveOrderPayout(
            order,
            fallbackFee: deliveryFeeTtc > 0 ? deliveryFeeTtc : DriverPayoutHelper.defaultFallbackDeliveryFee,
          )
        : 0.0;

    final double platformVatRate =
        (platformChargesVat && !territory.isVatExempt) ? territory.standardVatRate : 0.0;
    final double commissionHt = extractHtFromTtc(commissionTtc, platformVatRate);
    final double commissionVat = roundCurrency(commissionTtc - commissionHt);
    final double serviceFeesHt = extractHtFromTtc(platformServiceFeesTtc, platformVatRate);
    final double serviceFeesVat = roundCurrency(platformServiceFeesTtc - serviceFeesHt);

    return OrderTaxLine(
      order: order,
      effectiveDate: effectiveTaxDate(order),
      feeShareMode: effectiveMode,
      foodGrossTtc: foodGrossTtc,
      discountAmount: discountAmount,
      foodNetTtc: foodNetTtc,
      foodNetHt: foodNetHt,
      foodVatAmount: foodVatAmount,
      deliveryFeeTtc: deliveryFeeTtc,
      restaurantDeliveryTtc: restaurantDeliveryTtc,
      serviceFeesTtc: serviceFeesTtc,
      platformServiceFeesTtc: platformServiceFeesTtc,
      restaurantTransferAmount: restaurantTransferAmount,
      platformShareAmount: platformShareAmount,
      commissionTtc: commissionTtc,
      commissionHt: commissionHt,
      commissionVat: commissionVat,
      serviceFeesHt: serviceFeesHt,
      serviceFeesVat: serviceFeesVat,
      driverPayout: driverPayout,
      estimatedStripeFee: breakdown.estimatedStripeFee,
      vatTtcByRate: Map<double, double>.unmodifiable(vatTtcByRate),
      itemCountByRate: Map<double, int>.unmodifiable(itemCountByRate),
    );
  }

  static RestaurantTaxSummary buildRestaurantTaxSummary({
    required String restaurantId,
    required String restaurantName,
    required Iterable<OrderModel> orders,
    RestaurantFeeShareRule rule = const RestaurantFeeShareRule(),
    TaxTerritory territory = TaxTerritory.dromMartiniqueGuadeloupeReunion,
    RestaurantTaxRegime regime = RestaurantTaxRegime.reelAssujettiTva,
    bool includeInProgress = false,
    bool includeVersementLiberatoire = false,
    bool platformChargesVat = true,
  }) {
    int cancelledCount = 0;
    final List<OrderTaxLine> lines = [];

    for (final order in orders) {
      if (order.status == 4) {
        cancelledCount += 1;
        continue;
      }
      if (!isEligibleOrder(order, includeInProgress: includeInProgress)) continue;
      lines.add(
        computeOrderLine(
          order,
          rule: rule,
          territory: territory,
          platformChargesVat: platformChargesVat,
        ),
      );
    }

    lines.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

    double foodGrossTtc = 0.0;
    double discountTotal = 0.0;
    double foodNetTtc = 0.0;
    double restaurantDeliveryTtc = 0.0;
    double commissionTtc = 0.0;
    double netTransferredStripe = 0.0;
    int totalItemsCount = 0;
    final Map<double, double> aggregatedTtcByRate = {};
    final Map<double, int> aggregatedItemsByRate = {};

    for (final line in lines) {
      foodGrossTtc = roundCurrency(foodGrossTtc + line.foodGrossTtc);
      discountTotal = roundCurrency(discountTotal + line.discountAmount);
      foodNetTtc = roundCurrency(foodNetTtc + line.foodNetTtc);
      restaurantDeliveryTtc = roundCurrency(restaurantDeliveryTtc + line.restaurantDeliveryTtc);
      commissionTtc = roundCurrency(commissionTtc + line.commissionTtc);
      netTransferredStripe = roundCurrency(netTransferredStripe + line.restaurantTransferAmount);

      for (final entry in line.vatTtcByRate.entries) {
        aggregatedTtcByRate[entry.key] = roundCurrency((aggregatedTtcByRate[entry.key] ?? 0.0) + entry.value);
      }
      for (final entry in line.itemCountByRate.entries) {
        aggregatedItemsByRate[entry.key] = (aggregatedItemsByRate[entry.key] ?? 0) + entry.value;
        totalItemsCount += entry.value;
      }
      if (line.restaurantDeliveryTtc > 0) {
        final delRate = territory.standardVatRate;
        aggregatedTtcByRate[delRate] = roundCurrency(
          (aggregatedTtcByRate[delRate] ?? 0.0) + line.restaurantDeliveryTtc,
        );
      }
    }

    final double taxableSalesTtc = roundCurrency(foodNetTtc + restaurantDeliveryTtc);
    final bool vatApplies = regime.isVatLiable && !territory.isVatExempt;
    final List<VatRateBreakdownRow> vatBreakdown;
    final double taxableSalesHt;
    final double collectedVatTotal;
    final double platformVatRate =
        (platformChargesVat && vatApplies) ? territory.standardVatRate : 0.0;
    final double commissionHt = extractHtFromTtc(commissionTtc, platformVatRate);
    final double deductibleCommissionVat = vatApplies ? roundCurrency(commissionTtc - commissionHt) : 0.0;

    if (!vatApplies) {
      taxableSalesHt = taxableSalesTtc;
      collectedVatTotal = 0.0;
      vatBreakdown = taxableSalesTtc > 0 || totalItemsCount > 0
          ? [
              VatRateBreakdownRow(
                vatRate: 0.0,
                baseHt: taxableSalesTtc,
                vatAmount: 0.0,
                totalTtc: taxableSalesTtc,
                itemsCount: totalItemsCount,
              ),
            ]
          : const [];
    } else {
      final sortedRates = aggregatedTtcByRate.keys.toList()..sort();
      double sumHt = 0.0;
      final rows = <VatRateBreakdownRow>[];
      for (final rate in sortedRates) {
        final double ttc = roundCurrency(aggregatedTtcByRate[rate] ?? 0.0);
        final double ht = extractHtFromTtc(ttc, rate);
        final double vat = roundCurrency(ttc - ht);
        sumHt = roundCurrency(sumHt + ht);
        rows.add(
          VatRateBreakdownRow(
            vatRate: rate,
            baseHt: ht,
            vatAmount: vat,
            totalTtc: ttc,
            itemsCount: aggregatedItemsByRate[rate] ?? 0,
          ),
        );
      }
      vatBreakdown = rows;
      taxableSalesHt = sumHt;
      collectedVatTotal = roundCurrency(taxableSalesTtc - taxableSalesHt);
    }

    final double netVatDue = vatApplies ? roundCurrency(collectedVatTotal - deductibleCommissionVat) : 0.0;
    final double estimatedUrssaf =
        regime.isMicro ? roundCurrency(taxableSalesTtc * (regime.urssafRatePercent / 100.0)) : 0.0;
    final double estimatedVersementLiberatoire = (regime.isMicro && includeVersementLiberatoire)
        ? roundCurrency(taxableSalesTtc * (regime.versementLiberatoirePercent / 100.0))
        : 0.0;
    final double totalEstimatedMicroTaxes = roundCurrency(estimatedUrssaf + estimatedVersementLiberatoire);

    return RestaurantTaxSummary(
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      ordersCount: lines.length,
      cancelledOrdersCount: cancelledCount,
      foodGrossTtc: foodGrossTtc,
      discountTotal: discountTotal,
      foodNetTtc: foodNetTtc,
      restaurantDeliveryTtc: restaurantDeliveryTtc,
      taxableSalesTtc: taxableSalesTtc,
      taxableSalesHt: taxableSalesHt,
      collectedVatTotal: collectedVatTotal,
      vatBreakdown: List<VatRateBreakdownRow>.unmodifiable(vatBreakdown),
      commissionTtc: commissionTtc,
      commissionHt: commissionHt,
      deductibleCommissionVat: deductibleCommissionVat,
      netVatDue: netVatDue,
      netTransferredStripe: netTransferredStripe,
      estimatedUrssaf: estimatedUrssaf,
      estimatedVersementLiberatoire: estimatedVersementLiberatoire,
      totalEstimatedMicroTaxes: totalEstimatedMicroTaxes,
      orderLines: List<OrderTaxLine>.unmodifiable(lines),
    );
  }

  static PlatformTaxSummary buildPlatformTaxSummary({
    required Iterable<OrderModel> orders,
    Map<String, RestaurantModel> restaurantsById = const {},
    TaxTerritory territory = TaxTerritory.dromMartiniqueGuadeloupeReunion,
    PlatformDeliveryTaxMode deliveryTaxMode = PlatformDeliveryTaxMode.mandatePassThrough,
    bool includeInProgress = false,
  }) {
    final Map<String, List<OrderModel>> ordersByResto = {};
    int cancelledTotal = 0;

    for (final order in orders) {
      if (order.status == 4) {
        cancelledTotal += 1;
        continue;
      }
      if (!isEligibleOrder(order, includeInProgress: includeInProgress)) continue;
      final rId = order.restaurantId.trim().isNotEmpty ? order.restaurantId.trim() : 'unknown';
      ordersByResto.putIfAbsent(rId, () => []).add(order);
    }

    final List<RestaurantTaxSummary> restoSummaries = [];
    final List<OrderTaxLine> allLines = [];

    for (final entry in ordersByResto.entries) {
      final rId = entry.key;
      final restoModel = restaurantsById[rId];
      final rule = restoModel?.feeShareRule ?? const RestaurantFeeShareRule();
      final restoName = (restoModel != null && restoModel.name.trim().isNotEmpty)
          ? restoModel.name.trim()
          : (entry.value.first.restaurantName.trim().isNotEmpty
              ? entry.value.first.restaurantName.trim()
              : rId);

      final summary = buildRestaurantTaxSummary(
        restaurantId: rId,
        restaurantName: restoName,
        orders: entry.value,
        rule: rule,
        territory: territory,
        regime: RestaurantTaxRegime.reelAssujettiTva,
        includeInProgress: includeInProgress,
        platformChargesVat: true,
      );
      restoSummaries.add(summary);
      allLines.addAll(summary.orderLines);
    }

    restoSummaries.sort((a, b) {
      final commCmp = b.commissionTtc.compareTo(a.commissionTtc);
      if (commCmp != 0) return commCmp;
      return b.foodNetTtc.compareTo(a.foodNetTtc);
    });
    allLines.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

    final Set<String> activeDrivers = {};
    double totalGmvTtc = 0.0;
    double totalRestaurantTransfers = 0.0;
    double totalDriverPayouts = 0.0;
    double totalCommissionTtc = 0.0;
    double totalServiceFeesTtc = 0.0;
    double includedDeliveryTtc = 0.0;
    double estimatedStripeFees = 0.0;
    double totalFoodSalesTtc = 0.0;
    final Map<double, double> aggregatedFoodTtcByRate = {};
    final Map<double, int> aggregatedFoodItemsByRate = {};

    for (final line in allLines) {
      final dId = line.order.driverId?.trim() ?? '';
      if (dId.isNotEmpty) activeDrivers.add(dId);

      totalGmvTtc = roundCurrency(totalGmvTtc + line.order.totalAmount);
      totalRestaurantTransfers = roundCurrency(totalRestaurantTransfers + line.restaurantTransferAmount);
      totalDriverPayouts = roundCurrency(totalDriverPayouts + line.driverPayout);
      totalCommissionTtc = roundCurrency(totalCommissionTtc + line.commissionTtc);
      totalServiceFeesTtc = roundCurrency(totalServiceFeesTtc + line.platformServiceFeesTtc);
      estimatedStripeFees = roundCurrency(estimatedStripeFees + line.estimatedStripeFee);
      totalFoodSalesTtc = roundCurrency(totalFoodSalesTtc + line.foodNetTtc);

      if (deliveryTaxMode == PlatformDeliveryTaxMode.platformResold) {
        final double platformDel = roundCurrency(math.max(0.0, line.deliveryFeeTtc - line.restaurantDeliveryTtc));
        includedDeliveryTtc = roundCurrency(includedDeliveryTtc + platformDel);
      }

      for (final entry in line.vatTtcByRate.entries) {
        aggregatedFoodTtcByRate[entry.key] = roundCurrency(
          (aggregatedFoodTtcByRate[entry.key] ?? 0.0) + entry.value,
        );
      }
      for (final entry in line.itemCountByRate.entries) {
        aggregatedFoodItemsByRate[entry.key] = (aggregatedFoodItemsByRate[entry.key] ?? 0) + entry.value;
      }
    }

    final double platformVatRate = territory.isVatExempt ? 0.0 : territory.standardVatRate;
    final double totalCommissionHt = extractHtFromTtc(totalCommissionTtc, platformVatRate);
    final double totalCommissionVat = roundCurrency(totalCommissionTtc - totalCommissionHt);
    final double totalServiceFeesHt = extractHtFromTtc(totalServiceFeesTtc, platformVatRate);
    final double totalServiceFeesVat = roundCurrency(totalServiceFeesTtc - totalServiceFeesHt);
    final double includedDeliveryHt = extractHtFromTtc(includedDeliveryTtc, platformVatRate);
    final double includedDeliveryVat = roundCurrency(includedDeliveryTtc - includedDeliveryHt);

    final double openFoodRevenueTtc = roundCurrency(
      totalCommissionTtc + totalServiceFeesTtc + includedDeliveryTtc,
    );
    final double openFoodRevenueHt = roundCurrency(
      totalCommissionHt + totalServiceFeesHt + includedDeliveryHt,
    );
    final double openFoodCollectedVat = roundCurrency(openFoodRevenueTtc - openFoodRevenueHt);
    final double openFoodNetAfterStripe = roundCurrency(openFoodRevenueTtc - estimatedStripeFees);

    final List<VatRateBreakdownRow> foodVatBreakdown = [];
    double totalFoodSalesHt = 0.0;
    if (territory.isVatExempt) {
      totalFoodSalesHt = totalFoodSalesTtc;
      if (totalFoodSalesTtc > 0) {
        foodVatBreakdown.add(
          VatRateBreakdownRow(
            vatRate: 0.0,
            baseHt: totalFoodSalesTtc,
            vatAmount: 0.0,
            totalTtc: totalFoodSalesTtc,
            itemsCount: aggregatedFoodItemsByRate.values.fold(0, (a, b) => a + b),
          ),
        );
      }
    } else {
      final sortedRates = aggregatedFoodTtcByRate.keys.toList()..sort();
      for (final rate in sortedRates) {
        final double ttc = roundCurrency(aggregatedFoodTtcByRate[rate] ?? 0.0);
        final double ht = extractHtFromTtc(ttc, rate);
        final double vat = roundCurrency(ttc - ht);
        totalFoodSalesHt = roundCurrency(totalFoodSalesHt + ht);
        foodVatBreakdown.add(
          VatRateBreakdownRow(
            vatRate: rate,
            baseHt: ht,
            vatAmount: vat,
            totalTtc: ttc,
            itemsCount: aggregatedFoodItemsByRate[rate] ?? 0,
          ),
        );
      }
    }
    final double totalFoodVat = roundCurrency(totalFoodSalesTtc - totalFoodSalesHt);

    return PlatformTaxSummary(
      ordersCount: allLines.length,
      cancelledOrdersCount: cancelledTotal,
      restaurantsCount: restoSummaries.length,
      activeDriversCount: activeDrivers.length,
      totalGmvTtc: totalGmvTtc,
      totalRestaurantTransfers: totalRestaurantTransfers,
      totalDriverPayouts: totalDriverPayouts,
      totalCommissionTtc: totalCommissionTtc,
      totalCommissionHt: totalCommissionHt,
      totalCommissionVat: totalCommissionVat,
      totalServiceFeesTtc: totalServiceFeesTtc,
      totalServiceFeesHt: totalServiceFeesHt,
      totalServiceFeesVat: totalServiceFeesVat,
      includedDeliveryTtc: includedDeliveryTtc,
      includedDeliveryHt: includedDeliveryHt,
      includedDeliveryVat: includedDeliveryVat,
      openFoodRevenueTtc: openFoodRevenueTtc,
      openFoodRevenueHt: openFoodRevenueHt,
      openFoodCollectedVat: openFoodCollectedVat,
      estimatedStripeFees: estimatedStripeFees,
      openFoodNetAfterStripe: openFoodNetAfterStripe,
      totalFoodSalesTtc: totalFoodSalesTtc,
      totalFoodSalesHt: totalFoodSalesHt,
      totalFoodVat: totalFoodVat,
      foodVatBreakdown: List<VatRateBreakdownRow>.unmodifiable(foodVatBreakdown),
      restaurantSummaries: List<RestaurantTaxSummary>.unmodifiable(restoSummaries),
      orderLines: List<OrderTaxLine>.unmodifiable(allLines),
    );
  }

  static String generateRestaurantTaxSummaryCsv({
    required RestaurantTaxSummary summary,
    required String periodLabel,
    required TaxTerritory territory,
    required RestaurantTaxRegime regime,
  }) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('Type;Libellé;Taux;Base HT (€);TVA (€);Total TTC (€);Articles / Notes');
    buffer.writeln(
      [
        'INFO',
        _csvEscape('${summary.restaurantName} - $periodLabel'),
        _csvEscape(territory.shortLabelFr),
        '',
        '',
        '',
        _csvEscape('${regime.labelFr} (${summary.ordersCount} commandes)'),
      ].join(';'),
    );
    for (final row in summary.vatBreakdown) {
      buffer.writeln(
        [
          'TVA_VENTES',
          _csvEscape('Ventes taxables taux ${_fmtPct(row.vatRate)}'),
          _csvEscape(_fmtPct(row.vatRate)),
          _csvMoney(row.baseHt),
          _csvMoney(row.vatAmount),
          _csvMoney(row.totalTtc),
          '${row.itemsCount}',
        ].join(';'),
      );
    }
    buffer.writeln(
      [
        'TOTAL_VENTES',
        _csvEscape('Total CA imposable à déclarer (100 % plats avant commission)'),
        '',
        _csvMoney(summary.taxableSalesHt),
        _csvMoney(summary.collectedVatTotal),
        _csvMoney(summary.taxableSalesTtc),
        '${summary.ordersCount} cmd',
      ].join(';'),
    );
    buffer.writeln(
      [
        'COMMISSION',
        _csvEscape('Commission OpenFood (charge / TVA déductible)'),
        '',
        _csvMoney(summary.commissionHt),
        _csvMoney(summary.deductibleCommissionVat),
        _csvMoney(summary.commissionTtc),
        '',
      ].join(';'),
    );
    buffer.writeln(
      [
        'SOLDE_TVA',
        _csvEscape('Solde TVA nette estimé (TVA collectée - TVA déductible)'),
        '',
        '',
        _csvMoney(summary.netVatDue),
        '',
        '',
      ].join(';'),
    );
    if (regime.isMicro) {
      buffer.writeln(
        [
          'MICRO_URSSAF',
          _csvEscape('Cotisations URSSAF estimées'),
          _csvEscape(_fmtPct(regime.urssafRatePercent)),
          '',
          '',
          _csvMoney(summary.estimatedUrssaf),
          '',
        ].join(';'),
      );
      if (summary.estimatedVersementLiberatoire > 0) {
        buffer.writeln(
          [
            'MICRO_IR',
            _csvEscape('Versement libératoire IR estimé'),
            _csvEscape(_fmtPct(regime.versementLiberatoirePercent)),
            '',
            '',
            _csvMoney(summary.estimatedVersementLiberatoire),
            '',
          ].join(';'),
        );
      }
    }
    buffer.writeln(
      [
        'TRESORERIE',
        _csvEscape('Net viré sur compte Stripe restaurant'),
        '',
        '',
        '',
        _csvMoney(summary.netTransferredStripe),
        '',
      ].join(';'),
    );
    return buffer.toString();
  }

  static String generateRestaurantOrdersJournalCsv(RestaurantTaxSummary summary) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'Date;Heure;N° Commande;Plats Brut TTC (€);Remise (€);Plats Net TTC (€);Base HT (€);TVA Collectée (€);Livraison Resto (€);Commission OpenFood TTC (€);TVA Commission (€);Net Stripe Resto (€)',
    );
    for (final line in summary.orderLines) {
      final d = line.effectiveDate;
      final shortId = _shortId(line.order.id);
      buffer.writeln(
        [
          _fmtDate(d),
          _fmtTime(d),
          _csvEscape('#$shortId'),
          _csvMoney(line.foodGrossTtc),
          _csvMoney(line.discountAmount),
          _csvMoney(line.foodNetTtc),
          _csvMoney(line.foodNetHt),
          _csvMoney(line.foodVatAmount),
          _csvMoney(line.restaurantDeliveryTtc),
          _csvMoney(line.commissionTtc),
          _csvMoney(line.commissionVat),
          _csvMoney(line.restaurantTransferAmount),
        ].join(';'),
      );
    }
    return buffer.toString();
  }

  static String generatePlatformTaxSummaryCsv({
    required PlatformTaxSummary summary,
    required String periodLabel,
    required TaxTerritory territory,
    required PlatformDeliveryTaxMode deliveryTaxMode,
  }) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('Catégorie;Poste;Taux TVA;Montant HT (€);TVA (€);Montant TTC (€);Commentaire');
    buffer.writeln(
      [
        'INFO',
        _csvEscape('OpenFood Plateforme - $periodLabel'),
        _csvEscape(territory.shortLabelFr),
        '',
        '',
        '',
        _csvEscape(deliveryTaxMode.labelFr),
      ].join(';'),
    );
    final stdRateStr = _fmtPct(territory.isVatExempt ? 0.0 : territory.standardVatRate);
    buffer.writeln(
      [
        'CA_OPENFOOD',
        _csvEscape('Commissions sur ventes restaurants'),
        _csvEscape(stdRateStr),
        _csvMoney(summary.totalCommissionHt),
        _csvMoney(summary.totalCommissionVat),
        _csvMoney(summary.totalCommissionTtc),
        '${summary.ordersCount} cmd',
      ].join(';'),
    );
    buffer.writeln(
      [
        'CA_OPENFOOD',
        _csvEscape('Frais de service & petite commande clients'),
        _csvEscape(stdRateStr),
        _csvMoney(summary.totalServiceFeesHt),
        _csvMoney(summary.totalServiceFeesVat),
        _csvMoney(summary.totalServiceFeesTtc),
        '',
      ].join(';'),
    );
    if (deliveryTaxMode == PlatformDeliveryTaxMode.platformResold) {
      buffer.writeln(
        [
          'CA_OPENFOOD',
          _csvEscape('Frais de livraison refacturés OpenFood'),
          _csvEscape(stdRateStr),
          _csvMoney(summary.includedDeliveryHt),
          _csvMoney(summary.includedDeliveryVat),
          _csvMoney(summary.includedDeliveryTtc),
          '',
        ].join(';'),
      );
    }
    buffer.writeln(
      [
        'TOTAL_OPENFOOD',
        _csvEscape('TOTAL CA OPENFOOD À DÉCLARER (CA3)'),
        _csvEscape(stdRateStr),
        _csvMoney(summary.openFoodRevenueHt),
        _csvMoney(summary.openFoodCollectedVat),
        _csvMoney(summary.openFoodRevenueTtc),
        '',
      ].join(';'),
    );
    buffer.writeln(
      [
        'HORS_CA',
        _csvEscape('Fonds reversés aux restaurants (Stripe Connect)'),
        '',
        '',
        '',
        _csvMoney(summary.totalRestaurantTransfers),
        '${summary.restaurantsCount} restaurants',
      ].join(';'),
    );
    buffer.writeln(
      [
        'HORS_CA',
        _csvEscape('Fonds reversés / dus aux livreurs'),
        '',
        '',
        '',
        _csvMoney(summary.totalDriverPayouts),
        '${summary.activeDriversCount} livreurs',
      ].join(';'),
    );
    buffer.writeln(
      [
        'GMV',
        _csvEscape('Volume global encaissé (GMV Total)'),
        '',
        '',
        '',
        _csvMoney(summary.totalGmvTtc),
        'Hors CA propre',
      ].join(';'),
    );
    buffer.writeln(
      [
        'CHARGES',
        _csvEscape('Frais Stripe estimés (~1,5 % + 0,25 € / tx)'),
        '0 %',
        _csvMoney(summary.estimatedStripeFees),
        '0,00',
        _csvMoney(summary.estimatedStripeFees),
        'Exonérés TVA Art. 261 C CGI',
      ].join(';'),
    );
    return buffer.toString();
  }

  static String generatePlatformByRestaurantCsv(PlatformTaxSummary summary) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'Restaurant;Commandes;CA Plats Net TTC (€);Base HT Plats (€);TVA Collectée Resto (€);Commission OpenFood TTC (€);Commission HT (€);TVA Commission (€);Net Viré Stripe Resto (€)',
    );
    for (final r in summary.restaurantSummaries) {
      buffer.writeln(
        [
          _csvEscape(r.restaurantName),
          '${r.ordersCount}',
          _csvMoney(r.foodNetTtc),
          _csvMoney(r.taxableSalesHt),
          _csvMoney(r.collectedVatTotal),
          _csvMoney(r.commissionTtc),
          _csvMoney(r.commissionHt),
          _csvMoney(r.deductibleCommissionVat),
          _csvMoney(r.netTransferredStripe),
        ].join(';'),
      );
    }
    return buffer.toString();
  }

  static String generatePlatformOrdersJournalCsv(PlatformTaxSummary summary) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'Date;Heure;N° Commande;Restaurant;Total Client TTC (€);Plats Net TTC (€);Commission OpenFood TTC (€);Frais Service TTC (€);Frais Livraison (€);Net Viré Resto (€);Dû Livreur (€);Frais Stripe Est. (€)',
    );
    for (final line in summary.orderLines) {
      final d = line.effectiveDate;
      buffer.writeln(
        [
          _fmtDate(d),
          _fmtTime(d),
          _csvEscape('#${_shortId(line.order.id)}'),
          _csvEscape(line.order.restaurantName),
          _csvMoney(line.order.totalAmount),
          _csvMoney(line.foodNetTtc),
          _csvMoney(line.commissionTtc),
          _csvMoney(line.platformServiceFeesTtc),
          _csvMoney(line.deliveryFeeTtc),
          _csvMoney(line.restaurantTransferAmount),
          _csvMoney(line.driverPayout),
          _csvMoney(line.estimatedStripeFee),
        ].join(';'),
      );
    }
    return buffer.toString();
  }

  static String _shortId(String id) =>
      id.length > 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();

  static String _pad2(int v) => v.toString().padLeft(2, '0');

  static String _fmtDate(DateTime d) => '${_pad2(d.day)}/${_pad2(d.month)}/${d.year}';

  static String _fmtTime(DateTime d) => '${_pad2(d.hour)}:${_pad2(d.minute)}';

  static String formatPercent(double v) {
    if (v % 1 == 0) return '${v.toInt()} %';
    if ((v * 10) % 1 == 0) return '${v.toStringAsFixed(1).replaceAll('.', ',')} %';
    return '${v.toStringAsFixed(2).replaceAll('.', ',')} %';
  }

  static String _fmtPct(double v) => formatPercent(v);

  static String _csvMoney(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  static String _csvEscape(String value) {
    final clean = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (clean.contains(';') || clean.contains('"') || clean != value) {
      return '"${clean.replaceAll('"', '""')}"';
    }
    return clean;
  }
}
