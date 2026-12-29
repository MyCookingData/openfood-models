import 'package:cloud_firestore/cloud_firestore.dart';
import 'menu_formula_model.dart';
import 'restaurant_fee_share_helper.dart';
import 'restaurant_plan_model.dart';

class RestaurantModel {
  final String id;
  final String name;
  final String imageUrl;
  final double rating;
  final String status;
  final String type;
  final String zone;
  final double lat;
  final double lng;
  final String facebook;
  final String instagram;
  final String tiktok;
  final double? freeDeliveryThreshold;
  final String? stripeAccountId;
  final Map<String, dynamic>? openingHours;
  final double? startingPrice;
  final List<String> categoryOrder;
  final String feeShareMode;
  final double platformCommissionPercent;
  final double platformCommissionFixed;
  final String stripeFeeMode;
  final bool restaurantReceivesDeliveryFee;
  final bool isDisabled;
  final List<MenuTypeModel> menuTypes;

  // Palier / Formule modulable assignée par l'administrateur
  final String? planId;
  final String? planName;
  final String? planBadgeLabel;
  final String? planBadgeColor;
  final String? planBadgeIcon;
  final double planSubscriptionPrice;
  final String planBillingCycle;
  final String planDurationType;
  final DateTime? planStartedAt;
  final DateTime? planExpiresAt;
  final int planHighlightPriority;
  final bool planFeaturedInApp;
  final String planCommunicationLevel;
  final int planCommunicationPostsPerMonth;
  final int planCommunicationPushPerMonth;
  final String planCommunicationDetails;
  final List<String> planCustomPerks;

  // Barème de repli appliqué automatiquement si un abonnement limité expire
  final String planFallbackFeeShareMode;
  final double planFallbackCommissionPercent;
  final double planFallbackCommissionFixed;
  final String planFallbackStripeFeeMode;
  final bool planFallbackReceivesDeliveryFee;

  static const String hiddenStatus = 'caché';

  static const Set<String> _hiddenStatuses = <String>{
    'caché',
    'cache',
    'desactive',
    'désactivé',
    'hidden',
    'disabled',
  };

  static const Set<String> _capturedPaymentStatuses = <String>{
    'captured',
    'captured_manual_override',
    'succeeded',
  };

  static bool isHiddenStatus(String? rawStatus) {
    if (rawStatus == null) return false;
    return _hiddenStatuses.contains(rawStatus.trim().toLowerCase());
  }

  static bool isHiddenMap(Map<String, dynamic>? data) {
    if (data == null) return true;
    if (data['isDisabled'] == true) return true;
    return isHiddenStatus(data['status']?.toString());
  }

  static bool orderCountsAsSale(Map<String, dynamic> orderData) {
    final int status = (orderData['status'] as num?)?.toInt() ?? 0;
    if (status != 4) return true;
    final String paymentStatus = (orderData['paymentStatus'] ?? '').toString().trim().toLowerCase();
    return _capturedPaymentStatuses.contains(paymentStatus);
  }

  static int countSalesFromOrderMaps(Iterable<Map<String, dynamic>> orders) {
    int count = 0;
    for (final order in orders) {
      if (orderCountsAsSale(order)) {
        count++;
      }
    }
    return count;
  }

  bool get isVisibleToCustomers => !isDisabled && !isHiddenStatus(status);

  RestaurantModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.rating = 5.0,
    this.status = 'actif',
    this.type = '',
    this.zone = '',
    this.lat = 0.0,
    this.lng = 0.0,
    this.facebook = '',
    this.instagram = '',
    this.tiktok = '',
    this.freeDeliveryThreshold,
    this.stripeAccountId,
    this.openingHours,
    this.startingPrice,
    this.categoryOrder = const [],
    this.feeShareMode = FeeShareModes.commission,
    this.platformCommissionPercent = RestaurantFeeShareRule.defaultCommissionPercent,
    this.platformCommissionFixed = 0.0,
    this.stripeFeeMode = StripeFeeModes.platform,
    this.restaurantReceivesDeliveryFee = false,
    this.isDisabled = false,
    this.menuTypes = const [],
    this.planId,
    this.planName,
    this.planBadgeLabel,
    this.planBadgeColor,
    this.planBadgeIcon,
    this.planSubscriptionPrice = 0.0,
    this.planBillingCycle = PlanBillingCycles.monthly,
    this.planDurationType = PlanDurationTypes.infinite,
    this.planStartedAt,
    this.planExpiresAt,
    this.planHighlightPriority = 0,
    this.planFeaturedInApp = false,
    this.planCommunicationLevel = '',
    this.planCommunicationPostsPerMonth = 0,
    this.planCommunicationPushPerMonth = 0,
    this.planCommunicationDetails = '',
    this.planCustomPerks = const [],
    this.planFallbackFeeShareMode = FeeShareModes.commission,
    this.planFallbackCommissionPercent = RestaurantFeeShareRule.defaultCommissionPercent,
    this.planFallbackCommissionFixed = 0.0,
    this.planFallbackStripeFeeMode = StripeFeeModes.platform,
    this.planFallbackReceivesDeliveryFee = false,
  });

  bool get hasAssignedPlan => planId != null && planId!.trim().isNotEmpty;

  String get displayPlanBadgeLabel {
    final badge = planBadgeLabel?.trim() ?? '';
    if (badge.isNotEmpty) return badge;
    final pName = planName?.trim() ?? '';
    if (pName.isNotEmpty) return pName;
    return 'Standard';
  }

  bool isPlanExpiredAt([DateTime? now]) => RestaurantPlanHelper.isExpired(
        durationType: planDurationType,
        expiresAt: planExpiresAt,
        now: now,
      );

  bool get isPlanExpired => isPlanExpiredAt();

  bool get isPlanExpiringSoon {
    final days = RestaurantPlanHelper.daysRemaining(
      durationType: planDurationType,
      expiresAt: planExpiresAt,
    );
    return days != null && days >= 0 && days <= 7;
  }

  RestaurantFeeShareRule get feeShareRule => RestaurantFeeShareRule(
        feeShareMode: feeShareMode,
        platformCommissionPercent: platformCommissionPercent,
        platformCommissionFixed: platformCommissionFixed,
        stripeFeeMode: stripeFeeMode,
        restaurantReceivesDeliveryFee: restaurantReceivesDeliveryFee,
      );

  RestaurantFeeShareRule get fallbackFeeShareRule => RestaurantFeeShareRule(
        feeShareMode: planFallbackFeeShareMode,
        platformCommissionPercent: planFallbackCommissionPercent,
        platformCommissionFixed: planFallbackCommissionFixed,
        stripeFeeMode: planFallbackStripeFeeMode,
        restaurantReceivesDeliveryFee: planFallbackReceivesDeliveryFee,
      );

  RestaurantFeeShareRule effectiveFeeShareRuleAt([DateTime? now]) {
    if (isPlanExpiredAt(now)) {
      return fallbackFeeShareRule;
    }
    return feeShareRule;
  }

  RestaurantFeeShareRule get effectiveFeeShareRule => effectiveFeeShareRuleAt();

  int effectiveHighlightPriorityAt([DateTime? now]) {
    if (isPlanExpiredAt(now)) return 0;
    return planHighlightPriority.clamp(0, 100);
  }

  int get effectiveHighlightPriority => effectiveHighlightPriorityAt();

  bool effectiveFeaturedInAppAt([DateTime? now]) {
    if (isPlanExpiredAt(now)) return false;
    return planFeaturedInApp;
  }

  bool get effectiveFeaturedInApp => effectiveFeaturedInAppAt();

  /// Si aucune formule spécifique n'est sélectionnée (`!hasAssignedPlan`) et que
  /// [defaultPlan] est défini, retourne une copie de ce restaurant héritant de
  /// tous les paramètres de la formule par défaut tout en conservant `planId: null`.
  RestaurantModel withResolvedDefaultPlan(RestaurantPlanModel? defaultPlan) {
    if (hasAssignedPlan || defaultPlan == null) return this;
    final defaultRule = defaultPlan.feeShareRule;
    return RestaurantModel(
      id: id,
      name: name,
      imageUrl: imageUrl,
      rating: rating,
      status: status,
      type: type,
      zone: zone,
      lat: lat,
      lng: lng,
      facebook: facebook,
      instagram: instagram,
      tiktok: tiktok,
      freeDeliveryThreshold: freeDeliveryThreshold,
      stripeAccountId: stripeAccountId,
      openingHours: openingHours,
      startingPrice: startingPrice,
      categoryOrder: categoryOrder,
      feeShareMode: defaultRule.feeShareMode,
      platformCommissionPercent: defaultRule.platformCommissionPercent,
      platformCommissionFixed: defaultRule.platformCommissionFixed,
      stripeFeeMode: defaultRule.stripeFeeMode,
      restaurantReceivesDeliveryFee: defaultRule.restaurantReceivesDeliveryFee,
      menuTypes: menuTypes,
      isDisabled: isDisabled,
      planId: null,
      planName: defaultPlan.name.trim(),
      planBadgeLabel: defaultPlan.displayBadgeLabel,
      planBadgeColor: RestaurantPlanHelper.normalizeColorHex(defaultPlan.badgeColorHex),
      planBadgeIcon: RestaurantPlanHelper.normalizeIconKey(defaultPlan.badgeIconKey),
      planSubscriptionPrice: defaultPlan.monthlySubscriptionPrice,
      planBillingCycle: RestaurantPlanHelper.normalizeBillingCycle(defaultPlan.billingCycle),
      planDurationType: PlanDurationTypes.infinite,
      planStartedAt: planStartedAt,
      planExpiresAt: null,
      planHighlightPriority: defaultPlan.highlightPriority.clamp(0, 100),
      planFeaturedInApp: defaultPlan.featuredInApp,
      planCommunicationLevel: defaultPlan.communicationLevel.trim(),
      planCommunicationPostsPerMonth: defaultPlan.communicationPostsPerMonth,
      planCommunicationPushPerMonth: defaultPlan.communicationPushPerMonth,
      planCommunicationDetails: defaultPlan.communicationDetails.trim(),
      planCustomPerks: List<String>.from(defaultPlan.customPerks),
      planFallbackFeeShareMode: defaultRule.feeShareMode,
      planFallbackCommissionPercent: defaultRule.platformCommissionPercent,
      planFallbackCommissionFixed: defaultRule.platformCommissionFixed,
      planFallbackStripeFeeMode: defaultRule.stripeFeeMode,
      planFallbackReceivesDeliveryFee: defaultRule.restaurantReceivesDeliveryFee,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
    'rating': rating,
    'status': status,
    'type': type,
    'zone': zone,
    'lat': lat,
    'lng': lng,
    'facebook': facebook,
    'instagram': instagram,
    'tiktok': tiktok,
    'freeDeliveryThreshold': freeDeliveryThreshold,
    'stripeAccountId': stripeAccountId,
    'openingHours': openingHours,
    'startingPrice': startingPrice,
    'categoryOrder': categoryOrder,
    'feeShareMode': RestaurantFeeShareRule.normalizeMode(feeShareMode),
    'platformCommissionPercent': RestaurantFeeShareRule.sanitizePercent(platformCommissionPercent),
    'platformCommissionFixed': RestaurantFeeShareRule.sanitizeFixed(platformCommissionFixed),
    'stripeFeeMode': RestaurantFeeShareRule.normalizeStripeFeeMode(stripeFeeMode),
    'restaurantReceivesDeliveryFee': restaurantReceivesDeliveryFee,
    'isDisabled': isDisabled,
    'menuTypes': menuTypes.map((e) => e.toJson()).toList(),
    'planId': planId,
    'planName': planName,
    'planBadgeLabel': planBadgeLabel,
    'planBadgeColor': planBadgeColor != null
        ? RestaurantPlanHelper.normalizeColorHex(planBadgeColor)
        : null,
    'planBadgeIcon': planBadgeIcon != null
        ? RestaurantPlanHelper.normalizeIconKey(planBadgeIcon)
        : null,
    'planSubscriptionPrice': RestaurantFeeShareHelper.roundCurrency(
      planSubscriptionPrice < 0 ? 0.0 : planSubscriptionPrice,
    ),
    'planBillingCycle': RestaurantPlanHelper.normalizeBillingCycle(planBillingCycle),
    'planDurationType': RestaurantPlanHelper.normalizeDurationType(planDurationType),
    'planStartedAt': planStartedAt != null ? Timestamp.fromDate(planStartedAt!) : null,
    'planExpiresAt': planExpiresAt != null ? Timestamp.fromDate(planExpiresAt!) : null,
    'planHighlightPriority': planHighlightPriority.clamp(0, 100),
    'planFeaturedInApp': planFeaturedInApp,
    'planCommunicationLevel': planCommunicationLevel,
    'planCommunicationPostsPerMonth': planCommunicationPostsPerMonth < 0 ? 0 : planCommunicationPostsPerMonth,
    'planCommunicationPushPerMonth': planCommunicationPushPerMonth < 0 ? 0 : planCommunicationPushPerMonth,
    'planCommunicationDetails': planCommunicationDetails,
    'planCustomPerks': planCustomPerks,
    'planFallbackFeeShareMode': RestaurantFeeShareRule.normalizeMode(planFallbackFeeShareMode),
    'planFallbackCommissionPercent': RestaurantFeeShareRule.sanitizePercent(planFallbackCommissionPercent),
    'planFallbackCommissionFixed': RestaurantFeeShareRule.sanitizeFixed(planFallbackCommissionFixed),
    'planFallbackStripeFeeMode': RestaurantFeeShareRule.normalizeStripeFeeMode(planFallbackStripeFeeMode),
    'planFallbackReceivesDeliveryFee': planFallbackReceivesDeliveryFee,
  };

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    final rawStartingPrice = json['startingPrice'] ?? json['minProductPrice'] ?? json['minPrice'];
    double? parsedStartingPrice;
    if (rawStartingPrice is num) {
      parsedStartingPrice = rawStartingPrice.toDouble();
    } else if (rawStartingPrice is String) {
      final cleaned = rawStartingPrice.replaceAll('€', '').replaceAll(' ', '').replaceAll(',', '.').trim();
      parsedStartingPrice = double.tryParse(cleaned);
    }

    final rawCategoryOrder = json['categoryOrder'];
    final List<String> parsedCategoryOrder = rawCategoryOrder is List
        ? rawCategoryOrder
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : const [];

    num? parseNumField(dynamic raw) {
      if (raw is num) return raw;
      if (raw is String) return double.tryParse(raw.replaceAll(',', '.').trim());
      return null;
    }

    final String parsedStatus = (json['status'] ?? 'actif').toString();
    final bool parsedDisabled = json['isDisabled'] == true || isHiddenStatus(parsedStatus);

    return RestaurantModel(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Restaurant Inconnu',
      imageUrl: json['imageUrl'] ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      status: parsedDisabled ? hiddenStatus : parsedStatus,
      type: json['type'] ?? '',
      zone: json['zone'] ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
      facebook: json['facebook'] ?? '',
      instagram: json['instagram'] ?? '',
      tiktok: json['tiktok'] ?? '',
      freeDeliveryThreshold: (json['freeDeliveryThreshold'] as num?)?.toDouble(),
      stripeAccountId: json['stripeAccountId'],
      openingHours: json['openingHours'] != null ? Map<String, dynamic>.from(json['openingHours']) : null,
      startingPrice: parsedStartingPrice,
      categoryOrder: parsedCategoryOrder,
      feeShareMode: RestaurantFeeShareRule.normalizeMode(json['feeShareMode']?.toString()),
      platformCommissionPercent: RestaurantFeeShareRule.sanitizePercent(parseNumField(json['platformCommissionPercent'])),
      platformCommissionFixed: RestaurantFeeShareRule.sanitizeFixed(parseNumField(json['platformCommissionFixed'])),
      stripeFeeMode: RestaurantFeeShareRule.normalizeStripeFeeMode(json['stripeFeeMode']?.toString()),
      restaurantReceivesDeliveryFee: json['restaurantReceivesDeliveryFee'] == true,
      isDisabled: parsedDisabled,
      menuTypes: (json['menuTypes'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) => MenuTypeModel.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      planId: (json['planId']?.toString().trim().isNotEmpty == true)
          ? json['planId'].toString().trim()
          : null,
      planName: (json['planName']?.toString().trim().isNotEmpty == true)
          ? json['planName'].toString().trim()
          : null,
      planBadgeLabel: (json['planBadgeLabel']?.toString().trim().isNotEmpty == true)
          ? json['planBadgeLabel'].toString().trim()
          : null,
      planBadgeColor: (json['planBadgeColor']?.toString().trim().isNotEmpty == true)
          ? RestaurantPlanHelper.normalizeColorHex(json['planBadgeColor']?.toString())
          : null,
      planBadgeIcon: (json['planBadgeIcon']?.toString().trim().isNotEmpty == true)
          ? RestaurantPlanHelper.normalizeIconKey(json['planBadgeIcon']?.toString())
          : null,
      planSubscriptionPrice: RestaurantFeeShareHelper.roundCurrency(
        ((parseNumField(json['planSubscriptionPrice'])?.toDouble() ?? 0.0) < 0)
            ? 0.0
            : (parseNumField(json['planSubscriptionPrice'])?.toDouble() ?? 0.0),
      ),
      planBillingCycle: RestaurantPlanHelper.normalizeBillingCycle(
        json['planBillingCycle']?.toString(),
      ),
      planDurationType: RestaurantPlanHelper.normalizeDurationType(
        json['planDurationType']?.toString(),
      ),
      planStartedAt: RestaurantPlanHelper.parseDateTime(json['planStartedAt']),
      planExpiresAt: RestaurantPlanHelper.parseDateTime(json['planExpiresAt']),
      planHighlightPriority:
          (parseNumField(json['planHighlightPriority'])?.toInt() ?? 0).clamp(0, 100),
      planFeaturedInApp: json['planFeaturedInApp'] == true,
      planCommunicationLevel: (json['planCommunicationLevel'] ?? '').toString().trim(),
      planCommunicationPostsPerMonth:
          ((parseNumField(json['planCommunicationPostsPerMonth'])?.toInt() ?? 0) < 0)
              ? 0
              : (parseNumField(json['planCommunicationPostsPerMonth'])?.toInt() ?? 0),
      planCommunicationPushPerMonth:
          ((parseNumField(json['planCommunicationPushPerMonth'])?.toInt() ?? 0) < 0)
              ? 0
              : (parseNumField(json['planCommunicationPushPerMonth'])?.toInt() ?? 0),
      planCommunicationDetails: (json['planCommunicationDetails'] ?? '').toString().trim(),
      planCustomPerks: (json['planCustomPerks'] is List)
          ? (json['planCustomPerks'] as List)
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      planFallbackFeeShareMode: RestaurantFeeShareRule.normalizeMode(
        json['planFallbackFeeShareMode']?.toString(),
      ),
      planFallbackCommissionPercent: RestaurantFeeShareRule.sanitizePercent(
        parseNumField(json['planFallbackCommissionPercent']),
      ),
      planFallbackCommissionFixed: RestaurantFeeShareRule.sanitizeFixed(
        parseNumField(json['planFallbackCommissionFixed']),
      ),
      planFallbackStripeFeeMode: RestaurantFeeShareRule.normalizeStripeFeeMode(
        json['planFallbackStripeFeeMode']?.toString(),
      ),
      planFallbackReceivesDeliveryFee: json['planFallbackReceivesDeliveryFee'] == true,
    );
  }
}
