import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String id;
  final String userId;
  final String restaurantId;
  final String restaurantName;
  final int status; // 0: Attente, 1: Préparation, 2: Route, 3: Livré, 4: Annulé
  final double totalAmount;
  final List<Map<String, dynamic>> items;
  final DateTime createdAt;
  final String? deliveryAddress;
  final String? customerName;
  final String? customerPhone;
  final DateTime? deliveredAt;
  final double? customerLat;
  final double? customerLng;
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final int? prepTimeMinutes;
  final String? stripePaymentIntentId;
  final String? promoCodeId;
  final double? discountAmount;
  final String? promoFundedBy;
  final String? promoTarget;
  final String? paymentStatus;
  final double? driverPayout;
  final bool driverPaid;
  final DateTime? driverPaidAt;
  final DateTime? pickedUpAt;
  final double? subtotalAmount;
  final double? deliveryFee;
  final double? managementFee;
  final double? smallOrderFee;
  final double? restaurantAmount;
  final String? restaurantStripeAccountId;
  final String? driverStripeTransferId;
  final double? platformShareAmount;
  final String? feeShareMode;
  final String? customerEmail;
  final String? invoiceNumber;
  final DateTime? confirmationEmailSentAt;
  final DateTime? invoiceEmailSentAt;
  final bool restaurantPaid;
  final DateTime? restaurantPaidAt;
  final String? restaurantStripeTransferId;
  final String? restaurantTransferStatus;
  final String? driverTransferStatus;
  final String? stripeConnectMode;
  final bool payoutHold;
  final String? payoutHoldReason;
  final DateTime? payoutHoldAt;
  final double? refundedAmount;
  final DateTime? refundedAt;
  final String? stripeRefundId;
  final double? restaurantReversedAmount;
  final String? restaurantTransferReversalId;
  final double? driverReversedAmount;
  final String? driverTransferReversalId;
  final int reassignmentCount;
  final DateTime? lastReassignedAt;
  final String? lastReassignmentReason;
  final bool lastReassignmentAfterPickup;
  final List<Map<String, dynamic>> reassignmentHistory;
  final int? clientRating;
  final int? driverRating;
  final String? reviewComment;
  final DateTime? reviewedAt;

  OrderModel({
    required this.id,
    required this.userId,
    required this.restaurantId,
    required this.restaurantName,
    required this.status,
    required this.totalAmount,
    required this.items,
    required this.createdAt,
    this.deliveryAddress,
    this.customerName,
    this.customerPhone,
    this.deliveredAt,
    this.customerLat,
    this.customerLng,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.prepTimeMinutes,
    this.stripePaymentIntentId,
    this.promoCodeId,
    this.discountAmount,
    this.promoFundedBy,
    this.promoTarget,
    this.paymentStatus,
    this.driverPayout,
    this.driverPaid = false,
    this.driverPaidAt,
    this.pickedUpAt,
    this.subtotalAmount,
    this.deliveryFee,
    this.managementFee,
    this.smallOrderFee,
    this.restaurantAmount,
    this.restaurantStripeAccountId,
    this.driverStripeTransferId,
    this.platformShareAmount,
    this.feeShareMode,
    this.customerEmail,
    this.invoiceNumber,
    this.confirmationEmailSentAt,
    this.invoiceEmailSentAt,
    this.restaurantPaid = false,
    this.restaurantPaidAt,
    this.restaurantStripeTransferId,
    this.restaurantTransferStatus,
    this.driverTransferStatus,
    this.stripeConnectMode,
    this.payoutHold = false,
    this.payoutHoldReason,
    this.payoutHoldAt,
    this.refundedAmount,
    this.refundedAt,
    this.stripeRefundId,
    this.restaurantReversedAmount,
    this.restaurantTransferReversalId,
    this.driverReversedAmount,
    this.driverTransferReversalId,
    this.reassignmentCount = 0,
    this.lastReassignedAt,
    this.lastReassignmentReason,
    this.lastReassignmentAfterPickup = false,
    this.reassignmentHistory = const [],
    this.clientRating,
    this.driverRating,
    this.reviewComment,
    this.reviewedAt,
  });

  bool get isClickAndCollect =>
      deliveryAddress == null ||
      deliveryAddress!.trim().isEmpty ||
      deliveryAddress!.trim().toLowerCase() == 'à emporter';

  bool get hasAssignedDriver => driverId != null && driverId!.trim().isNotEmpty;

  bool get isPickedUpByDriver => pickedUpAt != null;

  DateTime get restaurantTransferEligibleAt => (deliveredAt ?? createdAt).add(const Duration(days: 5));

  bool get isRestaurantTransferDue =>
      status == 3 &&
      !restaurantPaid &&
      !payoutHold &&
      (refundedAmount == null || refundedAmount! <= 0) &&
      (restaurantStripeTransferId == null || restaurantStripeTransferId!.isEmpty) &&
      DateTime.now().isAfter(restaurantTransferEligibleAt);

  String get shortOrderNumber {
    final clean = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (clean.length >= 8) {
      return clean.substring(0, 8).toUpperCase();
    }
    return id.isNotEmpty ? id.toUpperCase() : 'NOUVELLE';
  }

  String get displayInvoiceNumber {
    final existing = invoiceNumber?.trim() ?? '';
    if (existing.isNotEmpty) return existing;
    final utc = createdAt.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    final clean = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final suffix = clean.length >= 6 ? clean.substring(0, 6) : clean.padRight(6, '0');
    return 'FAC-$y$m$d-$suffix';
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'status': status,
      'totalAmount': totalAmount,
      'items': items,
      'createdAt': Timestamp.fromDate(createdAt),
      'deliveryAddress': deliveryAddress,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'deliveredAt': deliveredAt != null ? Timestamp.fromDate(deliveredAt!) : null,
      'customerLat': customerLat,
      'customerLng': customerLng,
      'driverId': driverId,
      'driverName': driverName,
      'driverPhone': driverPhone,
      'prepTimeMinutes': prepTimeMinutes,
      'stripePaymentIntentId': stripePaymentIntentId,
      'promoCodeId': promoCodeId,
      'discountAmount': discountAmount,
      if (promoFundedBy != null) 'promoFundedBy': promoFundedBy,
      if (promoTarget != null) 'promoTarget': promoTarget,
      'paymentStatus': paymentStatus,
      if (driverPayout != null) 'driverPayout': driverPayout,
      'driverPaid': driverPaid,
      'driverPaidAt': driverPaidAt != null ? Timestamp.fromDate(driverPaidAt!) : null,
      'pickedUpAt': pickedUpAt != null ? Timestamp.fromDate(pickedUpAt!) : null,
      if (subtotalAmount != null) 'subtotalAmount': subtotalAmount,
      if (deliveryFee != null) 'deliveryFee': deliveryFee,
      if (managementFee != null) 'managementFee': managementFee,
      if (smallOrderFee != null) 'smallOrderFee': smallOrderFee,
      if (restaurantAmount != null) 'restaurantAmount': restaurantAmount,
      if (restaurantStripeAccountId != null) 'restaurantStripeAccountId': restaurantStripeAccountId,
      if (driverStripeTransferId != null) 'driverStripeTransferId': driverStripeTransferId,
      if (platformShareAmount != null) 'platformShareAmount': platformShareAmount,
      if (feeShareMode != null) 'feeShareMode': feeShareMode,
      if (customerEmail != null) 'customerEmail': customerEmail,
      if (invoiceNumber != null) 'invoiceNumber': invoiceNumber,
      if (confirmationEmailSentAt != null)
        'confirmationEmailSentAt': Timestamp.fromDate(confirmationEmailSentAt!),
      if (invoiceEmailSentAt != null)
        'invoiceEmailSentAt': Timestamp.fromDate(invoiceEmailSentAt!),
      if (restaurantPaid) 'restaurantPaid': restaurantPaid,
      if (restaurantPaidAt != null)
        'restaurantPaidAt': Timestamp.fromDate(restaurantPaidAt!),
      if (restaurantStripeTransferId != null)
        'restaurantStripeTransferId': restaurantStripeTransferId,
      if (restaurantTransferStatus != null)
        'restaurantTransferStatus': restaurantTransferStatus,
      if (driverTransferStatus != null) 'driverTransferStatus': driverTransferStatus,
      if (stripeConnectMode != null) 'stripeConnectMode': stripeConnectMode,
      if (payoutHold) 'payoutHold': payoutHold,
      if (payoutHoldReason != null) 'payoutHoldReason': payoutHoldReason,
      if (payoutHoldAt != null) 'payoutHoldAt': Timestamp.fromDate(payoutHoldAt!),
      if (refundedAmount != null) 'refundedAmount': refundedAmount,
      if (refundedAt != null) 'refundedAt': Timestamp.fromDate(refundedAt!),
      if (stripeRefundId != null) 'stripeRefundId': stripeRefundId,
      if (restaurantReversedAmount != null) 'restaurantReversedAmount': restaurantReversedAmount,
      if (restaurantTransferReversalId != null)
        'restaurantTransferReversalId': restaurantTransferReversalId,
      if (driverReversedAmount != null) 'driverReversedAmount': driverReversedAmount,
      if (driverTransferReversalId != null) 'driverTransferReversalId': driverTransferReversalId,
      if (reassignmentCount > 0) 'reassignmentCount': reassignmentCount,
      if (lastReassignedAt != null)
        'lastReassignedAt': Timestamp.fromDate(lastReassignedAt!),
      if (lastReassignmentReason != null)
        'lastReassignmentReason': lastReassignmentReason,
      if (lastReassignmentAfterPickup)
        'lastReassignmentAfterPickup': lastReassignmentAfterPickup,
      if (reassignmentHistory.isNotEmpty)
        'reassignmentHistory': reassignmentHistory,
      if (clientRating != null) 'clientRating': clientRating,
      if (driverRating != null) 'driverRating': driverRating,
      if (reviewComment != null) 'reviewComment': reviewComment,
      if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
    };
  }

  static DateTime? _parseOptionalDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
    return null;
  }

  static List<Map<String, dynamic>> _parseMapList(dynamic raw) {
    if (raw is! List) return const [];
    final result = <Map<String, dynamic>>[];
    for (final entry in raw) {
      if (entry is Map) {
        result.add(Map<String, dynamic>.from(entry));
      }
    }
    return result;
  }

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      restaurantId: data['restaurantId'] ?? '',
      restaurantName: data['restaurantName'] ?? 'Restaurant Inconnu',
      status: data['status'] ?? 0,
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      items: List<Map<String, dynamic>>.from(data['items'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deliveryAddress: data['deliveryAddress'],
      customerName: data['customerName'],
      customerPhone: data['customerPhone'],
      deliveredAt: _parseOptionalDate(data['deliveredAt']),
      customerLat: (data['customerLat'] as num?)?.toDouble(),
      customerLng: (data['customerLng'] as num?)?.toDouble(),
      driverId: data['driverId'] ?? data['livreurId'],
      driverName: data['driverName'],
      driverPhone: data['driverPhone'],
      prepTimeMinutes: data['prepTimeMinutes'] as int?,
      stripePaymentIntentId: data['stripePaymentIntentId'],
      promoCodeId: data['promoCodeId'],
      discountAmount: (data['discountAmount'] as num?)?.toDouble(),
      promoFundedBy: data['promoFundedBy']?.toString(),
      promoTarget: data['promoTarget']?.toString(),
      paymentStatus: data['paymentStatus'],
      driverPayout: (data['driverPayout'] as num?)?.toDouble(),
      driverPaid: data['driverPaid'] == true,
      driverPaidAt: _parseOptionalDate(data['driverPaidAt']),
      pickedUpAt: _parseOptionalDate(data['pickedUpAt']),
      subtotalAmount: (data['subtotalAmount'] as num?)?.toDouble(),
      deliveryFee: (data['deliveryFee'] as num?)?.toDouble(),
      managementFee: (data['managementFee'] as num?)?.toDouble(),
      smallOrderFee: (data['smallOrderFee'] as num?)?.toDouble(),
      restaurantAmount: (data['restaurantAmount'] as num?)?.toDouble(),
      restaurantStripeAccountId: data['restaurantStripeAccountId']?.toString(),
      driverStripeTransferId: data['driverStripeTransferId']?.toString(),
      platformShareAmount: (data['platformShareAmount'] as num?)?.toDouble(),
      feeShareMode: data['feeShareMode']?.toString(),
      customerEmail: data['customerEmail']?.toString(),
      invoiceNumber: data['invoiceNumber']?.toString(),
      confirmationEmailSentAt: _parseOptionalDate(data['confirmationEmailSentAt']),
      invoiceEmailSentAt: _parseOptionalDate(data['invoiceEmailSentAt']),
      restaurantPaid: data['restaurantPaid'] == true,
      restaurantPaidAt: _parseOptionalDate(data['restaurantPaidAt']),
      restaurantStripeTransferId: data['restaurantStripeTransferId']?.toString(),
      restaurantTransferStatus: data['restaurantTransferStatus']?.toString(),
      driverTransferStatus: data['driverTransferStatus']?.toString(),
      stripeConnectMode: data['stripeConnectMode']?.toString(),
      payoutHold: data['payoutHold'] == true,
      payoutHoldReason: data['payoutHoldReason']?.toString(),
      payoutHoldAt: _parseOptionalDate(data['payoutHoldAt']),
      refundedAmount: (data['refundedAmount'] as num?)?.toDouble(),
      refundedAt: _parseOptionalDate(data['refundedAt']),
      stripeRefundId: data['stripeRefundId']?.toString(),
      restaurantReversedAmount: (data['restaurantReversedAmount'] as num?)?.toDouble(),
      restaurantTransferReversalId: data['restaurantTransferReversalId']?.toString(),
      driverReversedAmount: (data['driverReversedAmount'] as num?)?.toDouble(),
      driverTransferReversalId: data['driverTransferReversalId']?.toString(),
      reassignmentCount: (data['reassignmentCount'] as num?)?.toInt() ?? 0,
      lastReassignedAt: _parseOptionalDate(data['lastReassignedAt']),
      lastReassignmentReason: data['lastReassignmentReason']?.toString(),
      lastReassignmentAfterPickup: data['lastReassignmentAfterPickup'] == true,
      reassignmentHistory: _parseMapList(data['reassignmentHistory']),
      clientRating: (data['clientRating'] as num?)?.toInt(),
      driverRating: (data['driverRating'] as num?)?.toInt(),
      reviewComment: data['reviewComment']?.toString(),
      reviewedAt: _parseOptionalDate(data['reviewedAt']),
    );
  }
}
