import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'restaurant_fee_share_helper.dart';

class PlanDurationTypes {
  static const String infinite = 'infinite';
  static const String untilDate = 'until_date';

  static const List<String> all = [infinite, untilDate];
}

class PlanBillingCycles {
  static const String monthly = 'monthly';
  static const String yearly = 'yearly';

  static const List<String> all = [monthly, yearly];
}

class PlanBadgeIcons {
  static const String store = 'store';
  static const String star = 'star';
  static const String workspacePremium = 'workspace_premium';
  static const String diamond = 'diamond';
  static const String rocket = 'rocket';
  static const String bolt = 'bolt';
  static const String militaryTech = 'military_tech';
  static const String verified = 'verified';
  static const String fire = 'local_fire_department';

  static const List<String> all = [
    store,
    star,
    workspacePremium,
    diamond,
    rocket,
    bolt,
    militaryTech,
    verified,
    fire,
  ];
}

class PlanBadgeColors {
  static const String emerald = '#10B981';
  static const String blue = '#3B82F6';
  static const String amber = '#F59E0B';
  static const String purple = '#A855F7';
  static const String red = '#EF4444';
  static const String pink = '#EC4899';
  static const String teal = '#14B8A6';
  static const String slate = '#94A3B8';

  static const List<String> all = [
    emerald,
    blue,
    amber,
    purple,
    red,
    pink,
    teal,
    slate,
  ];
}

class RestaurantPlanHelper {
  static String normalizeDurationType(String? raw) {
    final cleaned = raw?.trim().toLowerCase() ?? '';
    if (cleaned == PlanDurationTypes.untilDate) {
      return PlanDurationTypes.untilDate;
    }
    return PlanDurationTypes.infinite;
  }

  static String normalizeBillingCycle(String? raw) {
    final cleaned = raw?.trim().toLowerCase() ?? '';
    if (cleaned == PlanBillingCycles.yearly) {
      return PlanBillingCycles.yearly;
    }
    return PlanBillingCycles.monthly;
  }

  static String normalizeIconKey(String? raw) {
    final cleaned = raw?.trim() ?? '';
    if (PlanBadgeIcons.all.contains(cleaned)) return cleaned;
    return PlanBadgeIcons.store;
  }

  static String normalizeColorHex(String? raw) {
    final cleaned = (raw ?? '').trim().toUpperCase();
    if (cleaned.isEmpty) return PlanBadgeColors.emerald;
    final withHash = cleaned.startsWith('#') ? cleaned : '#$cleaned';
    if (RegExp(r'^#[0-9A-F]{6}$').hasMatch(withHash)) return withHash;
    if (RegExp(r'^#[0-9A-F]{8}$').hasMatch(withHash)) {
      return '#${withHash.substring(3)}';
    }
    return PlanBadgeColors.emerald;
  }

  static int parseHexColorInt(String? hex, {int fallback = 0xFF10B981}) {
    final raw = (hex ?? '').trim().toUpperCase().replaceFirst('#', '');
    if (raw.length == 6 && RegExp(r'^[0-9A-F]{6}$').hasMatch(raw)) {
      return int.parse('FF$raw', radix: 16);
    }
    if (raw.length == 8 && RegExp(r'^[0-9A-F]{8}$').hasMatch(raw)) {
      return int.parse(raw, radix: 16);
    }
    return fallback;
  }

  static DateTime? parseDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is num) return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      return DateTime.tryParse(trimmed);
    }
    if (raw is Map && raw['_seconds'] is num) {
      final sec = (raw['_seconds'] as num).toInt();
      final nano = (raw['_nanoseconds'] as num?)?.toInt() ?? 0;
      return DateTime.fromMillisecondsSinceEpoch(sec * 1000 + nano ~/ 1000000);
    }
    return null;
  }

  static bool isExpired({
    required String durationType,
    DateTime? expiresAt,
    DateTime? now,
  }) {
    if (normalizeDurationType(durationType) != PlanDurationTypes.untilDate) {
      return false;
    }
    if (expiresAt == null) return false;
    return (now ?? DateTime.now()).isAfter(expiresAt);
  }

  static int? daysRemaining({
    required String durationType,
    DateTime? expiresAt,
    DateTime? now,
  }) {
    if (normalizeDurationType(durationType) != PlanDurationTypes.untilDate) {
      return null;
    }
    if (expiresAt == null) return null;
    final ref = now ?? DateTime.now();
    final refDay = DateTime(ref.year, ref.month, ref.day);
    final expDay = DateTime(expiresAt.year, expiresAt.month, expiresAt.day);
    return expDay.difference(refDay).inDays;
  }

  static String formatDateFr(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  static String formatValidityFr({
    required String durationType,
    DateTime? expiresAt,
    DateTime? now,
  }) {
    if (normalizeDurationType(durationType) != PlanDurationTypes.untilDate ||
        expiresAt == null) {
      return 'Durée infinie';
    }
    final dateStr = formatDateFr(expiresAt);
    final ref = now ?? DateTime.now();
    if (isExpired(durationType: durationType, expiresAt: expiresAt, now: ref)) {
      return 'Expiré le $dateStr';
    }
    final remaining = daysRemaining(
      durationType: durationType,
      expiresAt: expiresAt,
      now: ref,
    );
    if (remaining != null && remaining <= 7) {
      if (remaining <= 0) return 'Expire aujourd\'hui ($dateStr)';
      return 'Expire dans $remaining j ($dateStr)';
    }
    return 'Jusqu\'au $dateStr';
  }

  static String formatPriceLabelFr(double price, String billingCycle) {
    final safePrice = math.max(0.0, price);
    if (safePrice <= 0.0) return 'Gratuit';
    final formatted = safePrice.toStringAsFixed(2).replaceAll('.', ',');
    final cycle = normalizeBillingCycle(billingCycle);
    return cycle == PlanBillingCycles.yearly
        ? '$formatted € / an'
        : '$formatted € / mois';
  }

  static double monthlyEquivalent(double price, String billingCycle) {
    final safePrice = math.max(0.0, price);
    if (normalizeBillingCycle(billingCycle) == PlanBillingCycles.yearly) {
      return RestaurantFeeShareHelper.roundCurrency(safePrice / 12.0);
    }
    return RestaurantFeeShareHelper.roundCurrency(safePrice);
  }

  /// Résout la formule par défaut parmi [plans] :
  /// priorité au premier palier actif avec `isDefault == true`,
  /// sinon le premier palier avec `isDefault == true`, sinon `null`.
  static RestaurantPlanModel? resolveDefaultPlan(
    Iterable<RestaurantPlanModel> plans,
  ) {
    RestaurantPlanModel? fallbackInactive;
    for (final plan in plans) {
      if (!plan.isDefault) continue;
      if (plan.isActive) return plan;
      fallbackInactive ??= plan;
    }
    return fallbackInactive;
  }
}

/// Configurable subscription tier/plan created and managed by administrators.
class RestaurantPlanModel {
  final String id;
  final String name;
  final String description;
  final String badgeLabel;
  final String badgeColorHex;
  final String badgeIconKey;
  final int sortOrder;
  final bool isActive;
  final bool isDefault;

  // Taxes & frais (actifs / appliqués aux calculs financiers)
  final String feeShareMode;
  final double platformCommissionPercent;
  final double platformCommissionFixed;
  final String stripeFeeMode;
  final bool restaurantReceivesDeliveryFee;
  final double monthlySubscriptionPrice;
  final String billingCycle;

  // Mise en avant (active / appliquée au tri dans l'app client)
  final int highlightPriority;
  final bool featuredInApp;

  // Communication (indicative pour l'instant)
  final String communicationLevel;
  final int communicationPostsPerMonth;
  final int communicationPushPerMonth;
  final String communicationDetails;
  final List<String> customPerks;

  final DateTime? updatedAt;

  const RestaurantPlanModel({
    required this.id,
    required this.name,
    this.description = '',
    this.badgeLabel = '',
    this.badgeColorHex = PlanBadgeColors.emerald,
    this.badgeIconKey = PlanBadgeIcons.store,
    this.sortOrder = 0,
    this.isActive = true,
    this.isDefault = false,
    this.feeShareMode = FeeShareModes.commission,
    this.platformCommissionPercent = RestaurantFeeShareRule.defaultCommissionPercent,
    this.platformCommissionFixed = 0.0,
    this.stripeFeeMode = StripeFeeModes.platform,
    this.restaurantReceivesDeliveryFee = false,
    this.monthlySubscriptionPrice = 0.0,
    this.billingCycle = PlanBillingCycles.monthly,
    this.highlightPriority = 0,
    this.featuredInApp = false,
    this.communicationLevel = '',
    this.communicationPostsPerMonth = 0,
    this.communicationPushPerMonth = 0,
    this.communicationDetails = '',
    this.customPerks = const [],
    this.updatedAt,
  });

  String get displayBadgeLabel =>
      badgeLabel.trim().isNotEmpty ? badgeLabel.trim() : name.trim();

  RestaurantFeeShareRule get feeShareRule => RestaurantFeeShareRule(
        feeShareMode: RestaurantFeeShareRule.normalizeMode(feeShareMode),
        platformCommissionPercent:
            RestaurantFeeShareRule.sanitizePercent(platformCommissionPercent),
        platformCommissionFixed:
            RestaurantFeeShareRule.sanitizeFixed(platformCommissionFixed),
        stripeFeeMode:
            RestaurantFeeShareRule.normalizeStripeFeeMode(stripeFeeMode),
        restaurantReceivesDeliveryFee: restaurantReceivesDeliveryFee,
      );

  String formatSubscriptionLabelFr() =>
      RestaurantPlanHelper.formatPriceLabelFr(
        monthlySubscriptionPrice,
        billingCycle,
      );

  RestaurantPlanModel copyWith({
    String? id,
    String? name,
    String? description,
    String? badgeLabel,
    String? badgeColorHex,
    String? badgeIconKey,
    int? sortOrder,
    bool? isActive,
    bool? isDefault,
    String? feeShareMode,
    double? platformCommissionPercent,
    double? platformCommissionFixed,
    String? stripeFeeMode,
    bool? restaurantReceivesDeliveryFee,
    double? monthlySubscriptionPrice,
    String? billingCycle,
    int? highlightPriority,
    bool? featuredInApp,
    String? communicationLevel,
    int? communicationPostsPerMonth,
    int? communicationPushPerMonth,
    String? communicationDetails,
    List<String>? customPerks,
    DateTime? updatedAt,
  }) {
    return RestaurantPlanModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      badgeLabel: badgeLabel ?? this.badgeLabel,
      badgeColorHex: badgeColorHex ?? this.badgeColorHex,
      badgeIconKey: badgeIconKey ?? this.badgeIconKey,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault ?? this.isDefault,
      feeShareMode: feeShareMode ?? this.feeShareMode,
      platformCommissionPercent:
          platformCommissionPercent ?? this.platformCommissionPercent,
      platformCommissionFixed:
          platformCommissionFixed ?? this.platformCommissionFixed,
      stripeFeeMode: stripeFeeMode ?? this.stripeFeeMode,
      restaurantReceivesDeliveryFee:
          restaurantReceivesDeliveryFee ?? this.restaurantReceivesDeliveryFee,
      monthlySubscriptionPrice:
          monthlySubscriptionPrice ?? this.monthlySubscriptionPrice,
      billingCycle: billingCycle ?? this.billingCycle,
      highlightPriority: highlightPriority ?? this.highlightPriority,
      featuredInApp: featuredInApp ?? this.featuredInApp,
      communicationLevel: communicationLevel ?? this.communicationLevel,
      communicationPostsPerMonth:
          communicationPostsPerMonth ?? this.communicationPostsPerMonth,
      communicationPushPerMonth:
          communicationPushPerMonth ?? this.communicationPushPerMonth,
      communicationDetails: communicationDetails ?? this.communicationDetails,
      customPerks: customPerks ?? this.customPerks,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson({bool includeUpdatedAt = true}) => {
        'id': id,
        'name': name.trim(),
        'description': description.trim(),
        'badgeLabel': displayBadgeLabel,
        'badgeColorHex': RestaurantPlanHelper.normalizeColorHex(badgeColorHex),
        'badgeIconKey': RestaurantPlanHelper.normalizeIconKey(badgeIconKey),
        'sortOrder': sortOrder,
        'isActive': isActive,
        'isDefault': isDefault,
        'feeShareMode': RestaurantFeeShareRule.normalizeMode(feeShareMode),
        'platformCommissionPercent':
            RestaurantFeeShareRule.sanitizePercent(platformCommissionPercent),
        'platformCommissionFixed':
            RestaurantFeeShareRule.sanitizeFixed(platformCommissionFixed),
        'stripeFeeMode':
            RestaurantFeeShareRule.normalizeStripeFeeMode(stripeFeeMode),
        'restaurantReceivesDeliveryFee': restaurantReceivesDeliveryFee,
        'monthlySubscriptionPrice': RestaurantFeeShareHelper.roundCurrency(
          math.max(0.0, monthlySubscriptionPrice),
        ),
        'billingCycle': RestaurantPlanHelper.normalizeBillingCycle(billingCycle),
        'highlightPriority': highlightPriority.clamp(0, 100),
        'featuredInApp': featuredInApp,
        'communicationLevel': communicationLevel.trim(),
        'communicationPostsPerMonth': math.max(0, communicationPostsPerMonth),
        'communicationPushPerMonth': math.max(0, communicationPushPerMonth),
        'communicationDetails': communicationDetails.trim(),
        'customPerks': customPerks
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        if (includeUpdatedAt && updatedAt != null)
          'updatedAt': Timestamp.fromDate(updatedAt!),
      };

  factory RestaurantPlanModel.fromJson(Map<String, dynamic> json) {
    num? parseNum(dynamic raw) {
      if (raw is num) return raw;
      if (raw is String) {
        return double.tryParse(raw.replaceAll(',', '.').replaceAll(' ', '').trim());
      }
      return null;
    }

    int parseInt(dynamic raw, {int fallback = 0}) {
      final n = parseNum(raw);
      if (n == null || n.isNaN || n.isInfinite) return fallback;
      return n.toInt();
    }

    final rawPerks = json['customPerks'];
    final perks = rawPerks is List
        ? rawPerks
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    final name = (json['name'] ?? '').toString().trim();
    final badgeLabel = (json['badgeLabel'] ?? name).toString().trim();

    return RestaurantPlanModel(
      id: (json['id'] ?? '').toString().trim(),
      name: name.isNotEmpty ? name : 'Palier',
      description: (json['description'] ?? '').toString().trim(),
      badgeLabel: badgeLabel,
      badgeColorHex: RestaurantPlanHelper.normalizeColorHex(
        json['badgeColorHex']?.toString(),
      ),
      badgeIconKey: RestaurantPlanHelper.normalizeIconKey(
        json['badgeIconKey']?.toString(),
      ),
      sortOrder: parseInt(json['sortOrder']),
      isActive: json['isActive'] != false,
      isDefault: json['isDefault'] == true,
      feeShareMode:
          RestaurantFeeShareRule.normalizeMode(json['feeShareMode']?.toString()),
      platformCommissionPercent: RestaurantFeeShareRule.sanitizePercent(
        parseNum(json['platformCommissionPercent']),
      ),
      platformCommissionFixed: RestaurantFeeShareRule.sanitizeFixed(
        parseNum(json['platformCommissionFixed']),
      ),
      stripeFeeMode: RestaurantFeeShareRule.normalizeStripeFeeMode(
        json['stripeFeeMode']?.toString(),
      ),
      restaurantReceivesDeliveryFee: json['restaurantReceivesDeliveryFee'] == true,
      monthlySubscriptionPrice: RestaurantFeeShareHelper.roundCurrency(
        math.max(0.0, parseNum(json['monthlySubscriptionPrice'])?.toDouble() ?? 0.0),
      ),
      billingCycle: RestaurantPlanHelper.normalizeBillingCycle(
        json['billingCycle']?.toString(),
      ),
      highlightPriority: parseInt(json['highlightPriority']).clamp(0, 100),
      featuredInApp: json['featuredInApp'] == true,
      communicationLevel: (json['communicationLevel'] ?? '').toString().trim(),
      communicationPostsPerMonth:
          math.max(0, parseInt(json['communicationPostsPerMonth'])),
      communicationPushPerMonth:
          math.max(0, parseInt(json['communicationPushPerMonth'])),
      communicationDetails: (json['communicationDetails'] ?? '').toString().trim(),
      customPerks: perks,
      updatedAt: RestaurantPlanHelper.parseDateTime(json['updatedAt']),
    );
  }

  /// Editable starter presets that admins can seed in one click.
  static List<RestaurantPlanModel> defaultStarterPlans() {
    return const [
      RestaurantPlanModel(
        id: 'standard',
        name: 'Standard',
        description:
            'Formule d\'entrée sans abonnement fixe, au barème standard OpenFood.',
        badgeLabel: 'Standard',
        badgeColorHex: PlanBadgeColors.emerald,
        badgeIconKey: PlanBadgeIcons.store,
        sortOrder: 0,
        isActive: true,
        isDefault: true,
        feeShareMode: FeeShareModes.commission,
        platformCommissionPercent: 22.0,
        platformCommissionFixed: 0.0,
        stripeFeeMode: StripeFeeModes.platform,
        restaurantReceivesDeliveryFee: false,
        monthlySubscriptionPrice: 0.0,
        billingCycle: PlanBillingCycles.monthly,
        highlightPriority: 0,
        featuredInApp: false,
        communicationLevel: 'Essentielle',
        communicationPostsPerMonth: 0,
        communicationPushPerMonth: 0,
        communicationDetails: 'Présence catalogue standard dans l\'application.',
        customPerks: [
          'Portail restaurateur & suivi temps réel',
          'Support standard par e-mail',
        ],
      ),
      RestaurantPlanModel(
        id: 'pro',
        name: 'Pro',
        description:
            'Commission réduite, meilleure visibilité et accompagnement communication mensuel.',
        badgeLabel: 'Pro',
        badgeColorHex: PlanBadgeColors.blue,
        badgeIconKey: PlanBadgeIcons.star,
        sortOrder: 1,
        isActive: true,
        isDefault: false,
        feeShareMode: FeeShareModes.commission,
        platformCommissionPercent: 15.0,
        platformCommissionFixed: 0.0,
        stripeFeeMode: StripeFeeModes.platform,
        restaurantReceivesDeliveryFee: false,
        monthlySubscriptionPrice: 49.0,
        billingCycle: PlanBillingCycles.monthly,
        highlightPriority: 20,
        featuredInApp: true,
        communicationLevel: 'Renforcée',
        communicationPostsPerMonth: 2,
        communicationPushPerMonth: 1,
        communicationDetails: '2 publications réseaux sociaux et 1 push client par mois.',
        customPerks: [
          'Priorité d\'affichage dans l\'application',
          'Support prioritaire',
        ],
      ),
      RestaurantPlanModel(
        id: 'premium',
        name: 'Premium',
        description:
            'Taux préférentiel, visibilité maximale et mise en avant communication complète.',
        badgeLabel: 'Premium',
        badgeColorHex: PlanBadgeColors.amber,
        badgeIconKey: PlanBadgeIcons.workspacePremium,
        sortOrder: 2,
        isActive: true,
        isDefault: false,
        feeShareMode: FeeShareModes.commission,
        platformCommissionPercent: 10.0,
        platformCommissionFixed: 0.0,
        stripeFeeMode: StripeFeeModes.platform,
        restaurantReceivesDeliveryFee: false,
        monthlySubscriptionPrice: 99.0,
        billingCycle: PlanBillingCycles.monthly,
        highlightPriority: 50,
        featuredInApp: true,
        communicationLevel: 'Complète',
        communicationPostsPerMonth: 4,
        communicationPushPerMonth: 2,
        communicationDetails:
            '4 publications, 2 campagnes push et relais bannières d\'accueil.',
        customPerks: [
          'Tête de liste prioritaire dans l\'application',
          'Accès prioritaire aux campagnes marketing',
        ],
      ),
    ];
  }
}
