class UserModel {
  final String id;
  final String email;
  final String name;
  final String role; // "admin", "restaurant_owner", "customer", "livreur"
  final String? restaurantId;
  final String? phone;
  final String? stripeAccountId;
  final DateTime? dateOfBirth;
  final double? avgRating;
  final int? ratingCount;
  final DateTime createdAt;
  final bool isActive;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.restaurantId,
    this.phone,
    this.stripeAccountId,
    this.dateOfBirth,
    this.avgRating,
    this.ratingCount,
    required this.createdAt,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'role': role,
    'restaurantId': restaurantId,
    'phone': phone,
    if (stripeAccountId != null) 'stripeAccountId': stripeAccountId,
    if (dateOfBirth != null) 'dateOfBirth': dateOfBirth!.toIso8601String(),
    if (avgRating != null) 'avgRating': avgRating,
    if (ratingCount != null) 'ratingCount': ratingCount,
    'createdAt': createdAt.toIso8601String(),
    'isActive': isActive,
  };

  static DateTime? _parseOptionalDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is String && raw.trim().isNotEmpty) return DateTime.tryParse(raw.trim());
    if (raw.runtimeType.toString() == 'Timestamp') {
      return raw.toDate() as DateTime?;
    }
    return null;
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final parsedDate = _parseOptionalDate(json['createdAt']) ?? DateTime.now();

    return UserModel(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'customer',
      restaurantId: json['restaurantId'],
      phone: json['phone'],
      stripeAccountId: json['stripeAccountId']?.toString(),
      dateOfBirth: _parseOptionalDate(json['dateOfBirth']),
      avgRating: (json['avgRating'] as num?)?.toDouble(),
      ratingCount: (json['ratingCount'] as num?)?.toInt(),
      createdAt: parsedDate,
      isActive: json['isActive'] ?? true,
    );
  }
}
