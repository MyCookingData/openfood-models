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

    return RestaurantModel(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Restaurant Inconnu',
      imageUrl: json['imageUrl'] ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      status: json['status'] ?? 'actif',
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
    );
  }
}
