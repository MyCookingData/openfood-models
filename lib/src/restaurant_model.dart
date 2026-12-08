import 'menu_formula_model.dart';
import 'restaurant_fee_share_helper.dart';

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
  });

  RestaurantFeeShareRule get feeShareRule => RestaurantFeeShareRule(
        feeShareMode: feeShareMode,
        platformCommissionPercent: platformCommissionPercent,
        platformCommissionFixed: platformCommissionFixed,
        stripeFeeMode: stripeFeeMode,
        restaurantReceivesDeliveryFee: restaurantReceivesDeliveryFee,
      );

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
    );
  }
}
