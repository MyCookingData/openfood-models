/// Modèles purs Dart (sans dépendance Firebase) pour le programme de parrainage
/// client-à-client d'OpenFood, configuré dans `settings/referral_program`.
class ReferralConfigModel {
  static const String firestoreDocId = 'referral_program';

  final bool isEnabled;
  final double minPurchaseAmount;
  final double rewardVoucherAmount;
  final double refereeRewardAmount;
  final double voucherMinOrderAmount;
  final int voucherValidityDays;
  final int? maxRewardsPerReferrer;
  final String triggerOnStatus; // 'delivered' | 'accepted'
  final DateTime? updatedAt;
  final String updatedBy;

  const ReferralConfigModel({
    this.isEnabled = true,
    this.minPurchaseAmount = 15.0,
    this.rewardVoucherAmount = 2.0,
    this.refereeRewardAmount = 0.0,
    this.voucherMinOrderAmount = 0.0,
    this.voucherValidityDays = 90,
    this.maxRewardsPerReferrer,
    this.triggerOnStatus = 'delivered',
    this.updatedAt,
    this.updatedBy = '',
  });

  static const ReferralConfigModel defaults = ReferralConfigModel();

  static String formatAmountFr(double amount) =>
      '${amount.toStringAsFixed(2).replaceAll('.', ',')} €';

  static String normalizeReferralCode(String raw) {
    return raw
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp(r'[^A-Z0-9\-]'), '');
  }

  bool isOrderStatusQualifying(int status) {
    if (triggerOnStatus == 'accepted') {
      return status == 1 || status == 2 || status == 3;
    }
    return status == 3;
  }

  bool isOrderAmountQualifying(double orderAmount) {
    return orderAmount >= minPurchaseAmount;
  }

  ReferralConfigModel copyWith({
    bool? isEnabled,
    double? minPurchaseAmount,
    double? rewardVoucherAmount,
    double? refereeRewardAmount,
    double? voucherMinOrderAmount,
    int? voucherValidityDays,
    int? maxRewardsPerReferrer,
    bool clearMaxRewardsPerReferrer = false,
    String? triggerOnStatus,
    DateTime? updatedAt,
    bool clearUpdatedAt = false,
    String? updatedBy,
  }) {
    return ReferralConfigModel(
      isEnabled: isEnabled ?? this.isEnabled,
      minPurchaseAmount: minPurchaseAmount ?? this.minPurchaseAmount,
      rewardVoucherAmount: rewardVoucherAmount ?? this.rewardVoucherAmount,
      refereeRewardAmount: refereeRewardAmount ?? this.refereeRewardAmount,
      voucherMinOrderAmount:
          voucherMinOrderAmount ?? this.voucherMinOrderAmount,
      voucherValidityDays: voucherValidityDays ?? this.voucherValidityDays,
      maxRewardsPerReferrer: clearMaxRewardsPerReferrer
          ? null
          : (maxRewardsPerReferrer ?? this.maxRewardsPerReferrer),
      triggerOnStatus: triggerOnStatus ?? this.triggerOnStatus,
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'isEnabled': isEnabled,
        'minPurchaseAmount': minPurchaseAmount,
        'rewardVoucherAmount': rewardVoucherAmount,
        'refereeRewardAmount': refereeRewardAmount,
        'voucherMinOrderAmount': voucherMinOrderAmount,
        'voucherValidityDays': voucherValidityDays,
        'maxRewardsPerReferrer': maxRewardsPerReferrer,
        'triggerOnStatus':
            triggerOnStatus == 'accepted' ? 'accepted' : 'delivered',
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
        'updatedBy': updatedBy,
      };

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    try {
      final result = (raw as dynamic).toDate();
      if (result is DateTime) return result;
    } catch (_) {}
    return null;
  }

  factory ReferralConfigModel.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) return defaults;
    final rawMin = (json['minPurchaseAmount'] as num?)?.toDouble();
    final rawReward = (json['rewardVoucherAmount'] as num?)?.toDouble();
    final rawRefereeReward = (json['refereeRewardAmount'] as num?)?.toDouble();
    final rawVoucherMin = (json['voucherMinOrderAmount'] as num?)?.toDouble();
    final rawValidity = (json['voucherValidityDays'] as num?)?.toInt();
    final rawMaxRewards = (json['maxRewardsPerReferrer'] as num?)?.toInt();
    final rawTrigger = (json['triggerOnStatus'] ?? '').toString().trim();

    return ReferralConfigModel(
      isEnabled: json['isEnabled'] != false,
      minPurchaseAmount:
          (rawMin != null && rawMin >= 0) ? rawMin : defaults.minPurchaseAmount,
      rewardVoucherAmount: (rawReward != null && rawReward >= 0)
          ? rawReward
          : defaults.rewardVoucherAmount,
      refereeRewardAmount: (rawRefereeReward != null && rawRefereeReward >= 0)
          ? rawRefereeReward
          : defaults.refereeRewardAmount,
      voucherMinOrderAmount: (rawVoucherMin != null && rawVoucherMin >= 0)
          ? rawVoucherMin
          : defaults.voucherMinOrderAmount,
      voucherValidityDays: (rawValidity != null && rawValidity >= 0)
          ? rawValidity
          : defaults.voucherValidityDays,
      maxRewardsPerReferrer:
          (rawMaxRewards != null && rawMaxRewards > 0) ? rawMaxRewards : null,
      triggerOnStatus: rawTrigger == 'accepted' ? 'accepted' : 'delivered',
      updatedAt: _parseDate(json['updatedAt']),
      updatedBy: (json['updatedBy'] ?? '').toString(),
    );
  }
}

class ReferralRecordModel {
  final String id;
  final String referrerUid;
  final String referrerEmail;
  final String referrerName;
  final String referralCode;
  final String refereeUid;
  final String refereeEmail;
  final String refereeName;
  final String status; // 'pending' | 'rewarded' | 'cancelled'
  final String? qualifyingOrderId;
  final double? qualifyingOrderAmount;
  final double minPurchaseAmount;
  final double rewardVoucherAmount;
  final String? referrerPromoCodeId;
  final String? referrerPromoCode;
  final String? refereePromoCodeId;
  final String? refereePromoCode;
  final DateTime? createdAt;
  final DateTime? rewardedAt;

  const ReferralRecordModel({
    required this.id,
    required this.referrerUid,
    this.referrerEmail = '',
    this.referrerName = '',
    required this.referralCode,
    required this.refereeUid,
    this.refereeEmail = '',
    this.refereeName = '',
    this.status = 'pending',
    this.qualifyingOrderId,
    this.qualifyingOrderAmount,
    this.minPurchaseAmount = 15.0,
    this.rewardVoucherAmount = 2.0,
    this.referrerPromoCodeId,
    this.referrerPromoCode,
    this.refereePromoCodeId,
    this.refereePromoCode,
    this.createdAt,
    this.rewardedAt,
  });

  bool get isPending => status == 'pending';
  bool get isRewarded => status == 'rewarded';

  Map<String, dynamic> toJson() => {
        'id': id,
        'referrerUid': referrerUid,
        'referrerEmail': referrerEmail,
        'referrerName': referrerName,
        'referralCode': referralCode,
        'refereeUid': refereeUid,
        'refereeEmail': refereeEmail,
        'refereeName': refereeName,
        'status': status,
        if (qualifyingOrderId != null) 'qualifyingOrderId': qualifyingOrderId,
        if (qualifyingOrderAmount != null)
          'qualifyingOrderAmount': qualifyingOrderAmount,
        'minPurchaseAmount': minPurchaseAmount,
        'rewardVoucherAmount': rewardVoucherAmount,
        if (referrerPromoCodeId != null)
          'referrerPromoCodeId': referrerPromoCodeId,
        if (referrerPromoCode != null) 'referrerPromoCode': referrerPromoCode,
        if (refereePromoCodeId != null)
          'refereePromoCodeId': refereePromoCodeId,
        if (refereePromoCode != null) 'refereePromoCode': refereePromoCode,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        if (rewardedAt != null) 'rewardedAt': rewardedAt!.toIso8601String(),
      };

  static String? _nullableStr(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    return s.isEmpty ? null : s;
  }

  factory ReferralRecordModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
  }) {
    final resolvedId = (id ?? json['id'] ?? json['refereeUid'] ?? '').toString();
    return ReferralRecordModel(
      id: resolvedId,
      referrerUid: (json['referrerUid'] ?? '').toString(),
      referrerEmail: (json['referrerEmail'] ?? '').toString(),
      referrerName: (json['referrerName'] ?? '').toString(),
      referralCode: (json['referralCode'] ?? '').toString(),
      refereeUid: (json['refereeUid'] ?? resolvedId).toString(),
      refereeEmail: (json['refereeEmail'] ?? '').toString(),
      refereeName: (json['refereeName'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      qualifyingOrderId: _nullableStr(json['qualifyingOrderId']),
      qualifyingOrderAmount: (json['qualifyingOrderAmount'] as num?)?.toDouble(),
      minPurchaseAmount: (json['minPurchaseAmount'] as num?)?.toDouble() ?? 15.0,
      rewardVoucherAmount:
          (json['rewardVoucherAmount'] as num?)?.toDouble() ?? 2.0,
      referrerPromoCodeId: _nullableStr(json['referrerPromoCodeId']),
      referrerPromoCode: _nullableStr(json['referrerPromoCode']),
      refereePromoCodeId: _nullableStr(json['refereePromoCodeId']),
      refereePromoCode: _nullableStr(json['refereePromoCode']),
      createdAt: ReferralConfigModel._parseDate(json['createdAt']),
      rewardedAt: ReferralConfigModel._parseDate(json['rewardedAt']),
    );
  }
}

class ReferralVoucherItem {
  final String promoId;
  final String code;
  final double value;
  final double minAmount;
  final bool isActive;
  final bool isUsed;
  final DateTime? expirationDate;
  final DateTime? createdAt;
  final String role; // 'referrer' | 'referee'

  const ReferralVoucherItem({
    required this.promoId,
    required this.code,
    required this.value,
    this.minAmount = 0.0,
    this.isActive = true,
    this.isUsed = false,
    this.expirationDate,
    this.createdAt,
    this.role = 'referrer',
  });

  bool get isExpired =>
      expirationDate != null && expirationDate!.isBefore(DateTime.now());

  bool get isUsable => isActive && !isUsed && !isExpired;

  factory ReferralVoucherItem.fromJson(Map<String, dynamic> json) {
    final currentUses = (json['currentUses'] as num?)?.toInt() ?? 0;
    final maxUses = (json['maxUses'] as num?)?.toInt();
    final isUsedFlag = json['isUsed'] == true ||
        (maxUses != null && maxUses > 0 && currentUses >= maxUses);
    final rawRole = (json['role'] ?? 'referrer').toString().trim();
    return ReferralVoucherItem(
      promoId: (json['promoId'] ?? json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      minAmount: (json['minAmount'] as num?)?.toDouble() ?? 0.0,
      isActive: json['isActive'] != false,
      isUsed: isUsedFlag,
      expirationDate: ReferralConfigModel._parseDate(json['expirationDate']),
      createdAt: ReferralConfigModel._parseDate(json['createdAt']),
      role: rawRole == 'referee' ? 'referee' : 'referrer',
    );
  }
}
