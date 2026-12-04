import 'dart:math' as math;
import 'order_model.dart';

enum PayoutPeriodGranularity { day, week, month }

class DriverSummaryRow {
  final String driverId;
  final String driverName;
  final String driverPhone;
  final String? vehicleType;
  final String? stripeAccountId;
  final int deliveredOrdersCount;
  final int inProgressOrdersCount;
  final double totalOrderVolume;
  final double totalAmountDue;
  final double paidAmount;
  final double unpaidAmount;
  final int unpaidOrdersCount;
  final List<OrderModel> deliveredOrders;

  const DriverSummaryRow({
    required this.driverId,
    required this.driverName,
    required this.driverPhone,
    this.vehicleType,
    this.stripeAccountId,
    required this.deliveredOrdersCount,
    required this.inProgressOrdersCount,
    required this.totalOrderVolume,
    required this.totalAmountDue,
    required this.paidAmount,
    required this.unpaidAmount,
    required this.unpaidOrdersCount,
    required this.deliveredOrders,
  });

  double get averagePayoutPerOrder => deliveredOrdersCount > 0
      ? DriverPayoutHelper.roundCurrency(totalAmountDue / deliveredOrdersCount)
      : 0.0;
}

class PeriodSummaryRow {
  final String periodKey;
  final String periodLabel;
  final DateTime periodStart;
  final int activeDriversCount;
  final int deliveredOrdersCount;
  final double totalOrderVolume;
  final double totalAmountDue;
  final double paidAmount;
  final double unpaidAmount;

  const PeriodSummaryRow({
    required this.periodKey,
    required this.periodLabel,
    required this.periodStart,
    required this.activeDriversCount,
    required this.deliveredOrdersCount,
    required this.totalOrderVolume,
    required this.totalAmountDue,
    required this.paidAmount,
    required this.unpaidAmount,
  });
}

class _DriverAccumulator {
  final String driverId;
  String? fallbackName;
  String? fallbackPhone;
  int inProgressOrdersCount = 0;
  double totalOrderVolume = 0.0;
  double totalAmountDue = 0.0;
  double paidAmount = 0.0;
  int unpaidOrdersCount = 0;
  final List<OrderModel> deliveredOrders = [];

  _DriverAccumulator(this.driverId);
}

class _PeriodAccumulator {
  final String periodKey;
  final String periodLabel;
  final DateTime periodStart;
  final Set<String> activeDrivers = {};
  int deliveredOrdersCount = 0;
  double totalOrderVolume = 0.0;
  double totalAmountDue = 0.0;
  double paidAmount = 0.0;

  _PeriodAccumulator({
    required this.periodKey,
    required this.periodLabel,
    required this.periodStart,
  });
}

/// Shared driver payout calculations, period/driver aggregations, and CSV exports.
class DriverPayoutHelper {
  static const double defaultFallbackDeliveryFee = 2.50;
  static final RegExp stripeAccountIdRegex = RegExp(r'^acct_[A-Za-z0-9]+$');

  /// Validates whether [value] looks like a Stripe Connect account ID (`acct_...`).
  static bool isValidStripeAccountId(String? value) {
    if (value == null) return false;
    return stripeAccountIdRegex.hasMatch(value.trim());
  }

  static const List<String> frenchMonthNames = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  static double roundCurrency(double value) => (value * 100).round() / 100.0;

  /// Returns 100% of the order's delivery fee, or [fallbackFee] for legacy orders missing `deliveryFee`.
  static double calculatePayout(
    double? deliveryFee, {
    double fallbackFee = defaultFallbackDeliveryFee,
  }) {
    if (deliveryFee == null || deliveryFee.isNaN || deliveryFee.isInfinite) {
      return roundCurrency(math.max(0.0, fallbackFee));
    }
    return roundCurrency(math.max(0.0, deliveryFee));
  }

  static bool isLegacyInflatedTenPercentPayout({
    required double driverPayout,
    required double baseDeliveryFee,
    required double orderTotalAmount,
  }) {
    if (orderTotalAmount <= 0 || driverPayout <= baseDeliveryFee) return false;
    final expectedInflated = roundCurrency(baseDeliveryFee + (orderTotalAmount * 0.10));
    return (driverPayout - expectedInflated).abs() <= 0.02;
  }

  static double resolveOrderPayout(
    OrderModel order, {
    double fallbackFee = defaultFallbackDeliveryFee,
  }) {
    final double baseFee = calculatePayout(order.deliveryFee, fallbackFee: fallbackFee);
    if (order.driverPayout != null) {
      if (!order.driverPaid &&
          isLegacyInflatedTenPercentPayout(
            driverPayout: order.driverPayout!,
            baseDeliveryFee: baseFee,
            orderTotalAmount: order.totalAmount,
          )) {
        return baseFee;
      }
      return roundCurrency(math.max(0.0, order.driverPayout!));
    }
    return baseFee;
  }

  /// An order counts toward driver payouts when assigned to a driver and delivered (`status == 3`).
  static bool isDeliveredForPayout(OrderModel order) {
    final dId = order.driverId?.trim() ?? '';
    return dId.isNotEmpty && order.status == 3;
  }

  static DateTime effectiveOrderDate(OrderModel order) {
    return order.deliveredAt ?? order.createdAt;
  }

  static String resolveDriverName(
    String driverId, {
    Map<String, Map<String, dynamic>> driverProfiles = const {},
    String? fallbackOrderName,
  }) {
    final profileName = driverProfiles[driverId]?['name']?.toString().trim();
    if (profileName != null && profileName.isNotEmpty) return profileName;
    final orderName = fallbackOrderName?.trim();
    if (orderName != null && orderName.isNotEmpty) return orderName;
    final prefixLen = math.min(6, driverId.length);
    return 'Livreur (${driverId.substring(0, prefixLen)})';
  }

  static String resolveDriverPhone(
    String driverId, {
    Map<String, Map<String, dynamic>> driverProfiles = const {},
    String? fallbackOrderPhone,
  }) {
    final profilePhone = driverProfiles[driverId]?['phone']?.toString().trim();
    if (profilePhone != null && profilePhone.isNotEmpty) return profilePhone;
    final orderPhone = fallbackOrderPhone?.trim();
    if (orderPhone != null && orderPhone.isNotEmpty) return orderPhone;
    final profileEmail = driverProfiles[driverId]?['email']?.toString().trim();
    if (profileEmail != null && profileEmail.isNotEmpty) return profileEmail;
    return '';
  }

  static List<DriverSummaryRow> buildDriverSummaries(
    Iterable<OrderModel> orders, {
    Map<String, Map<String, dynamic>> driverProfiles = const {},
    double fallbackFee = defaultFallbackDeliveryFee,
  }) {
    final Map<String, _DriverAccumulator> accByDriver = {};

    for (final order in orders) {
      final driverId = order.driverId?.trim() ?? '';
      if (driverId.isEmpty) continue;

      final acc = accByDriver.putIfAbsent(driverId, () => _DriverAccumulator(driverId));
      if ((acc.fallbackName == null || acc.fallbackName!.isEmpty) &&
          (order.driverName?.trim().isNotEmpty ?? false)) {
        acc.fallbackName = order.driverName!.trim();
      }
      if ((acc.fallbackPhone == null || acc.fallbackPhone!.isEmpty) &&
          (order.driverPhone?.trim().isNotEmpty ?? false)) {
        acc.fallbackPhone = order.driverPhone!.trim();
      }

      if (order.status == 2) {
        acc.inProgressOrdersCount += 1;
      } else if (order.status == 3) {
        final payout = resolveOrderPayout(
          order,
          fallbackFee: fallbackFee,
        );
        acc.deliveredOrders.add(order);
        acc.totalOrderVolume += order.totalAmount;
        acc.totalAmountDue += payout;
        if (order.driverPaid) {
          acc.paidAmount += payout;
        } else {
          acc.unpaidOrdersCount += 1;
        }
      }
    }

    final rows = accByDriver.values.map((acc) {
      acc.deliveredOrders.sort(
        (a, b) => effectiveOrderDate(b).compareTo(effectiveOrderDate(a)),
      );
      final due = roundCurrency(acc.totalAmountDue);
      final paid = roundCurrency(acc.paidAmount);
      final unpaid = roundCurrency(due - paid);
      final vehicle = driverProfiles[acc.driverId]?['vehicleType']?.toString().trim();
      final stripeAcc = driverProfiles[acc.driverId]?['stripeAccountId']?.toString().trim();

      return DriverSummaryRow(
        driverId: acc.driverId,
        driverName: resolveDriverName(
          acc.driverId,
          driverProfiles: driverProfiles,
          fallbackOrderName: acc.fallbackName,
        ),
        driverPhone: resolveDriverPhone(
          acc.driverId,
          driverProfiles: driverProfiles,
          fallbackOrderPhone: acc.fallbackPhone,
        ),
        vehicleType: (vehicle != null && vehicle.isNotEmpty) ? vehicle : null,
        stripeAccountId: (stripeAcc != null && stripeAcc.isNotEmpty) ? stripeAcc : null,
        deliveredOrdersCount: acc.deliveredOrders.length,
        inProgressOrdersCount: acc.inProgressOrdersCount,
        totalOrderVolume: roundCurrency(acc.totalOrderVolume),
        totalAmountDue: due,
        paidAmount: paid,
        unpaidAmount: unpaid,
        unpaidOrdersCount: acc.unpaidOrdersCount,
        deliveredOrders: List<OrderModel>.unmodifiable(acc.deliveredOrders),
      );
    }).toList();

    rows.sort((a, b) {
      final unpaidCmp = b.unpaidAmount.compareTo(a.unpaidAmount);
      if (unpaidCmp != 0) return unpaidCmp;
      final dueCmp = b.totalAmountDue.compareTo(a.totalAmountDue);
      if (dueCmp != 0) return dueCmp;
      return a.driverName.toLowerCase().compareTo(b.driverName.toLowerCase());
    });

    return rows;
  }

  static List<PeriodSummaryRow> buildPeriodSummaries(
    Iterable<OrderModel> orders, {
    required PayoutPeriodGranularity granularity,
    double fallbackFee = defaultFallbackDeliveryFee,
  }) {
    final Map<String, _PeriodAccumulator> accByPeriod = {};

    for (final order in orders) {
      if (!isDeliveredForPayout(order)) continue;
      final d = effectiveOrderDate(order);
      final _PeriodKeyInfo info = _periodKeyForDate(d, granularity);

      final acc = accByPeriod.putIfAbsent(
        info.key,
        () => _PeriodAccumulator(
          periodKey: info.key,
          periodLabel: info.label,
          periodStart: info.start,
        ),
      );

      final payout = resolveOrderPayout(
        order,
        fallbackFee: fallbackFee,
      );
      acc.activeDrivers.add(order.driverId!.trim());
      acc.deliveredOrdersCount += 1;
      acc.totalOrderVolume += order.totalAmount;
      acc.totalAmountDue += payout;
      if (order.driverPaid) {
        acc.paidAmount += payout;
      }
    }

    final rows = accByPeriod.values.map((acc) {
      final due = roundCurrency(acc.totalAmountDue);
      final paid = roundCurrency(acc.paidAmount);
      return PeriodSummaryRow(
        periodKey: acc.periodKey,
        periodLabel: acc.periodLabel,
        periodStart: acc.periodStart,
        activeDriversCount: acc.activeDrivers.length,
        deliveredOrdersCount: acc.deliveredOrdersCount,
        totalOrderVolume: roundCurrency(acc.totalOrderVolume),
        totalAmountDue: due,
        paidAmount: paid,
        unpaidAmount: roundCurrency(due - paid),
      );
    }).toList();

    rows.sort((a, b) => b.periodStart.compareTo(a.periodStart));
    return rows;
  }

  static _PeriodKeyInfo _periodKeyForDate(DateTime d, PayoutPeriodGranularity granularity) {
    switch (granularity) {
      case PayoutPeriodGranularity.day:
        final start = DateTime(d.year, d.month, d.day);
        return _PeriodKeyInfo(
          key: '${d.year}-${_pad2(d.month)}-${_pad2(d.day)}',
          label: '${_pad2(d.day)}/${_pad2(d.month)}/${d.year}',
          start: start,
        );
      case PayoutPeriodGranularity.week:
        final monday = DateTime(d.year, d.month, d.day - (d.weekday - 1));
        final sunday = monday.add(const Duration(days: 6));
        final thursday = monday.add(const Duration(days: 3));
        final weekNum = (thursday.difference(DateTime(thursday.year, 1, 1)).inDays ~/ 7) + 1;
        return _PeriodKeyInfo(
          key: '${thursday.year}-W${_pad2(weekNum)}',
          label:
              'Sem. $weekNum (${_pad2(monday.day)}/${_pad2(monday.month)} – ${_pad2(sunday.day)}/${_pad2(sunday.month)}/${sunday.year})',
          start: monday,
        );
      case PayoutPeriodGranularity.month:
        final start = DateTime(d.year, d.month, 1);
        final monthName = frenchMonthNames[d.month - 1];
        return _PeriodKeyInfo(
          key: '${d.year}-${_pad2(d.month)}',
          label: '$monthName ${d.year}',
          start: start,
        );
    }
  }

  static String generateDriversSummaryCsv(List<DriverSummaryRow> rows) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'Livreur;Téléphone;Véhicule;Courses livrées;En cours;CA livré (€);Montant dû (€);Déjà payé (€);Reste à payer (€);Moyenne / course (€)',
    );
    for (final row in rows) {
      buffer.writeln([
        _csvEscape(row.driverName),
        _csvEscape(row.driverPhone),
        _csvEscape(row.vehicleType ?? ''),
        row.deliveredOrdersCount.toString(),
        row.inProgressOrdersCount.toString(),
        _csvMoney(row.totalOrderVolume),
        _csvMoney(row.totalAmountDue),
        _csvMoney(row.paidAmount),
        _csvMoney(row.unpaidAmount),
        _csvMoney(row.averagePayoutPerOrder),
      ].join(';'));
    }
    return buffer.toString();
  }

  static String generateOrdersCsv(
    List<OrderModel> deliveredOrders, {
    Map<String, Map<String, dynamic>> driverProfiles = const {},
    double fallbackFee = defaultFallbackDeliveryFee,
  }) {
    final sorted = List<OrderModel>.from(deliveredOrders)
      ..sort((a, b) => effectiveOrderDate(b).compareTo(effectiveOrderDate(a)));

    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'Date;Heure;N° Commande;Livreur;Restaurant;Total commande (€);Dû livreur (€);Statut règlement;Date règlement',
    );
    for (final order in sorted) {
      final date = effectiveOrderDate(order);
      final dId = order.driverId?.trim() ?? '';
      final driverName = resolveDriverName(
        dId,
        driverProfiles: driverProfiles,
        fallbackOrderName: order.driverName,
      );
      final payout = resolveOrderPayout(
        order,
        fallbackFee: fallbackFee,
      );
      final shortId = order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase();
      final paidDateStr = order.driverPaidAt != null
          ? '${_pad2(order.driverPaidAt!.day)}/${_pad2(order.driverPaidAt!.month)}/${order.driverPaidAt!.year}'
          : '';

      buffer.writeln([
        '${_pad2(date.day)}/${_pad2(date.month)}/${date.year}',
        '${_pad2(date.hour)}:${_pad2(date.minute)}',
        _csvEscape('#$shortId'),
        _csvEscape(driverName),
        _csvEscape(order.restaurantName),
        _csvMoney(order.totalAmount),
        _csvMoney(payout),
        _csvEscape(order.driverPaid ? 'Payé' : 'À payer'),
        _csvEscape(paidDateStr),
      ].join(';'));
    }
    return buffer.toString();
  }

  static String _pad2(int value) => value.toString().padLeft(2, '0');

  static String _csvMoney(double value) => value.toStringAsFixed(2).replaceAll('.', ',');

  static String _csvEscape(String value) {
    final clean = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (clean.contains(';') || clean.contains('"') || clean != value) {
      return '"${clean.replaceAll('"', '""')}"';
    }
    return clean;
  }
}

class _PeriodKeyInfo {
  final String key;
  final String label;
  final DateTime start;
  const _PeriodKeyInfo({
    required this.key,
    required this.label,
    required this.start,
  });
}
