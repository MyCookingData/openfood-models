import 'package:cloud_firestore/cloud_firestore.dart';

enum CarouselActionType { none, open_restaurant, open_product, open_url, open_promo_code }
enum CarouselPlacement { home, restaurant }
enum CarouselScheduleStatus { inactive, scheduled, active, expired }

class CarouselModel {
  final String id;
  final String emoji;
  final String title;
  final String subtitle;
  final String tagText;
  final String chipText;
  final List<String> gradientColorsHex;
  final String ctaText;
  final bool showCta;
  final bool isSponsored;
  final String? imageUrl;
  final String? logoUrl;

  final CarouselActionType actionType;
  final String? actionPayload;
  final CarouselPlacement placement;

  final bool isActive;
  final int sortOrder;

  final DateTime? validDateStart;
  final DateTime? validDateEnd;
  final List<int>? validDaysOfWeek;
  final String? validTimeStart;
  final String? validTimeEnd;

  final int? minOrders;
  final int? maxOrders;
  final double? minTotalSpent;
  final double? maxTotalSpent;
  final String? targetRestaurantId;

  CarouselModel({
    required this.id,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.tagText,
    required this.chipText,
    required this.gradientColorsHex,
    required this.ctaText,
    this.showCta = true,
    this.isSponsored = false,
    this.imageUrl,
    this.logoUrl,
    this.actionType = CarouselActionType.none,
    this.actionPayload,
    this.placement = CarouselPlacement.home,
    this.isActive = true,
    this.sortOrder = 0,
    this.validDateStart,
    this.validDateEnd,
    this.validDaysOfWeek,
    this.validTimeStart,
    this.validTimeEnd,
    this.minOrders,
    this.maxOrders,
    this.minTotalSpent,
    this.maxTotalSpent,
    this.targetRestaurantId,
  });

  static DateTime? parseCalendarDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) {
      final d = value.toDate();
      return DateTime(d.year, d.month, d.day);
    }
    if (value is DateTime) {
      return DateTime(value.year, value.month, value.day);
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
      if (match != null) {
        final year = int.tryParse(match.group(1)!);
        final month = int.tryParse(match.group(2)!);
        final day = int.tryParse(match.group(3)!);
        if (year != null && month != null && day != null) {
          return DateTime(year, month, day);
        }
      }
      final parsed = DateTime.tryParse(trimmed);
      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    }
    return null;
  }

  static String? formatCalendarDateIso(DateTime? date) {
    if (date == null) return null;
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatCalendarDateFr(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  static int? _parseTimeToMinutes(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return hour * 60 + minute;
  }

  bool isWithinDateRange([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (validDateStart != null) {
      final start = DateTime(
        validDateStart!.year,
        validDateStart!.month,
        validDateStart!.day,
      );
      if (today.isBefore(start)) return false;
    }
    if (validDateEnd != null) {
      final end = DateTime(
        validDateEnd!.year,
        validDateEnd!.month,
        validDateEnd!.day,
      );
      if (today.isAfter(end)) return false;
    }
    return true;
  }

  bool isWithinSchedule([DateTime? now]) {
    if (!isActive) return false;
    final ref = now ?? DateTime.now();
    if (!isWithinDateRange(ref)) return false;
    if (validDaysOfWeek != null && validDaysOfWeek!.isNotEmpty) {
      if (!validDaysOfWeek!.contains(ref.weekday)) return false;
    }

    final startMinutes = _parseTimeToMinutes(validTimeStart);
    final endMinutes = _parseTimeToMinutes(validTimeEnd);
    final currentMinutes = ref.hour * 60 + ref.minute;

    if (startMinutes != null && endMinutes != null) {
      if (startMinutes <= endMinutes) {
        if (currentMinutes < startMinutes || currentMinutes > endMinutes) {
          return false;
        }
      } else {
        // Créneau chevauchant minuit (ex. 22:00 -> 02:00)
        if (currentMinutes < startMinutes && currentMinutes > endMinutes) {
          return false;
        }
      }
    } else if (startMinutes != null) {
      if (currentMinutes < startMinutes) return false;
    } else if (endMinutes != null) {
      if (currentMinutes > endMinutes) return false;
    }

    return true;
  }

  CarouselScheduleStatus scheduleStatus([DateTime? now]) {
    if (!isActive) return CarouselScheduleStatus.inactive;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (validDateStart != null) {
      final start = DateTime(
        validDateStart!.year,
        validDateStart!.month,
        validDateStart!.day,
      );
      if (today.isBefore(start)) return CarouselScheduleStatus.scheduled;
    }
    if (validDateEnd != null) {
      final end = DateTime(
        validDateEnd!.year,
        validDateEnd!.month,
        validDateEnd!.day,
      );
      if (today.isAfter(end)) return CarouselScheduleStatus.expired;
    }
    return CarouselScheduleStatus.active;
  }

  String? formattedDateRangeFr() {
    if (validDateStart == null && validDateEnd == null) return null;
    if (validDateStart != null && validDateEnd != null) {
      final start = DateTime(
        validDateStart!.year,
        validDateStart!.month,
        validDateStart!.day,
      );
      final end = DateTime(
        validDateEnd!.year,
        validDateEnd!.month,
        validDateEnd!.day,
      );
      if (start == end) {
        return 'Le ${formatCalendarDateFr(start)}';
      }
      return 'Du ${formatCalendarDateFr(start)} au ${formatCalendarDateFr(end)}';
    }
    if (validDateStart != null) {
      return 'À partir du ${formatCalendarDateFr(validDateStart!)}';
    }
    return 'Jusqu\'au ${formatCalendarDateFr(validDateEnd!)}';
  }

  bool get shouldDisplayCta => showCta && ctaText.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'emoji': emoji,
        'title': title,
        'subtitle': subtitle,
        'tagText': tagText,
        'chipText': chipText,
        'gradientColorsHex': gradientColorsHex,
        'ctaText': ctaText,
        'showCta': showCta,
        'isSponsored': isSponsored,
        'imageUrl': imageUrl,
        'logoUrl': logoUrl,
        'actionType': actionType.name,
        'actionPayload': actionPayload,
        'placement': placement.name,
        'isActive': isActive,
        'sortOrder': sortOrder,
        'validDateStart': formatCalendarDateIso(validDateStart),
        'validDateEnd': formatCalendarDateIso(validDateEnd),
        'validDaysOfWeek': validDaysOfWeek,
        'validTimeStart': validTimeStart,
        'validTimeEnd': validTimeEnd,
        'minOrders': minOrders,
        'maxOrders': maxOrders,
        'minTotalSpent': minTotalSpent,
        'maxTotalSpent': maxTotalSpent,
        'targetRestaurantId': targetRestaurantId,
      };

  factory CarouselModel.fromJson(Map<String, dynamic> json) {
    return CarouselModel(
      id: json['id'] ?? '',
      emoji: json['emoji'] ?? '👋',
      title: json['title'] ?? '',
      subtitle: json['subtitle'] ?? '',
      tagText: json['tagText'] ?? '',
      chipText: json['chipText'] ?? '',
      gradientColorsHex: (json['gradientColorsHex'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['#1E8B3A', '#104A1F'],
      ctaText: json['ctaText'] ?? 'Découvrir',
      showCta: json['showCta'] as bool? ?? true,
      isSponsored: json['isSponsored'] ?? false,
      imageUrl: json['imageUrl'],
      logoUrl: json['logoUrl'],
      actionType: CarouselActionType.values.firstWhere(
        (e) => e.name == json['actionType'],
        orElse: () => CarouselActionType.none,
      ),
      actionPayload: json['actionPayload'],
      placement: CarouselPlacement.values.firstWhere(
        (e) => e.name == json['placement'],
        orElse: () => CarouselPlacement.home,
      ),
      isActive: json['isActive'] ?? true,
      sortOrder: json['sortOrder'] ?? 0,
      validDateStart: parseCalendarDate(json['validDateStart']),
      validDateEnd: parseCalendarDate(json['validDateEnd']),
      validDaysOfWeek: (json['validDaysOfWeek'] as List<dynamic>?)
          ?.map((e) => e as int)
          .toList(),
      validTimeStart: json['validTimeStart'],
      validTimeEnd: json['validTimeEnd'],
      minOrders: json['minOrders'],
      maxOrders: json['maxOrders'],
      minTotalSpent: (json['minTotalSpent'] as num?)?.toDouble(),
      maxTotalSpent: (json['maxTotalSpent'] as num?)?.toDouble(),
      targetRestaurantId: json['targetRestaurantId'],
    );
  }

  factory CarouselModel.fromFirestore(DocumentSnapshot doc) {
    final data = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
    data['id'] = doc.id;
    return CarouselModel.fromJson(data);
  }
}
