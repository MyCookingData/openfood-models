import 'analytics_event.dart';
import 'carousel_model.dart';

class BannerAnalyticsEventTypes {
  static const String eventType = 'banner';
  static const String actionImpression = 'impression';
  static const String actionClick = 'click';
}

class BannerKpiMetrics {
  final String bannerId;
  final String bannerTitle;
  final CarouselPlacement placement;
  final String? restaurantId;
  final bool isSponsored;
  final int impressions;
  final int clicks;
  final int uniqueViewers;
  final int uniqueClickers;
  final DateTime? lastInteractionAt;
  final CarouselModel? banner;

  const BannerKpiMetrics({
    required this.bannerId,
    required this.bannerTitle,
    required this.placement,
    this.restaurantId,
    this.isSponsored = false,
    this.impressions = 0,
    this.clicks = 0,
    this.uniqueViewers = 0,
    this.uniqueClickers = 0,
    this.lastInteractionAt,
    this.banner,
  });

  double get ctrPercent =>
      impressions > 0 ? (clicks / impressions) * 100.0 : 0.0;
}

class BannerKpiSummary {
  final int totalImpressions;
  final int totalClicks;
  final int uniqueViewers;
  final int uniqueClickers;
  final int activeBannersCount;
  final List<BannerKpiMetrics> perBanner;

  const BannerKpiSummary({
    this.totalImpressions = 0,
    this.totalClicks = 0,
    this.uniqueViewers = 0,
    this.uniqueClickers = 0,
    this.activeBannersCount = 0,
    this.perBanner = const [],
  });

  double get ctrPercent =>
      totalImpressions > 0 ? (totalClicks / totalImpressions) * 100.0 : 0.0;

  Map<String, BannerKpiMetrics> get byBannerId => {
        for (final m in perBanner) m.bannerId: m,
      };
}

class _MutableBannerBucket {
  final String bannerId;
  String bannerTitle;
  CarouselPlacement placement;
  String? restaurantId;
  bool isSponsored;
  CarouselModel? banner;
  int impressions = 0;
  int clicks = 0;
  final Set<String> viewerIds = {};
  final Set<String> clickerIds = {};
  DateTime? lastInteractionAt;

  _MutableBannerBucket({
    required this.bannerId,
    required this.bannerTitle,
    required this.placement,
    this.restaurantId,
    this.isSponsored = false,
    this.banner,
  });
}

class BannerAnalyticsHelper {
  const BannerAnalyticsHelper._();

  static String? resolveBannerRestaurantId(CarouselModel banner) {
    final target = banner.targetRestaurantId?.trim() ?? '';
    if (target.isNotEmpty) return target;
    if (banner.actionType == CarouselActionType.open_restaurant) {
      final payload = banner.actionPayload?.trim() ?? '';
      if (payload.isNotEmpty) return payload;
    }
    return null;
  }

  static bool bannerConcernsRestaurant(
    CarouselModel banner, {
    required String restaurantId,
    String? restaurantName,
  }) {
    final idKey = restaurantId.trim().toLowerCase();
    final nameKey = (restaurantName ?? '').trim().toLowerCase();
    if (idKey.isEmpty && nameKey.isEmpty) return false;

    bool matches(String? raw) {
      final clean = (raw ?? '').trim().toLowerCase();
      if (clean.isEmpty) return false;
      if (idKey.isNotEmpty && clean == idKey) return true;
      if (nameKey.isNotEmpty && clean == nameKey) return true;
      return false;
    }

    if (matches(banner.targetRestaurantId)) return true;
    if (banner.actionType == CarouselActionType.open_restaurant &&
        matches(banner.actionPayload)) {
      return true;
    }
    return false;
  }

  static bool eventConcernsRestaurant(
    AnalyticsEvent event, {
    required String restaurantId,
    String? restaurantName,
    Set<String> matchingBannerIds = const {},
  }) {
    final bannerId = (event.eventData['bannerId'] ?? '').toString().trim();
    if (bannerId.isNotEmpty && matchingBannerIds.contains(bannerId)) {
      return true;
    }

    final idKey = restaurantId.trim().toLowerCase();
    final nameKey = (restaurantName ?? '').trim().toLowerCase();
    final evResto =
        (event.eventData['restaurantId'] ?? '').toString().trim().toLowerCase();
    if (evResto.isEmpty) return false;
    if (idKey.isNotEmpty && evResto == idKey) return true;
    if (nameKey.isNotEmpty && evResto == nameKey) return true;
    return false;
  }

  static String _resolveVisitorKey(AnalyticsEvent event) {
    final uid = event.userId?.trim() ?? '';
    if (uid.isNotEmpty) return 'u:$uid';
    final sid = (event.eventData['sessionId'] ?? '').toString().trim();
    if (sid.isNotEmpty) return 's:$sid';
    return 'e:${event.id}';
  }

  static CarouselPlacement _parsePlacement(dynamic raw) {
    final str = (raw ?? '').toString().trim();
    return CarouselPlacement.values.firstWhere(
      (e) => e.name == str,
      orElse: () => CarouselPlacement.home,
    );
  }

  static BannerKpiSummary aggregate({
    required Iterable<CarouselModel> banners,
    required Iterable<AnalyticsEvent> events,
    DateTime? startDate,
    DateTime? endDate,
    String? restaurantId,
    String? restaurantName,
    DateTime? now,
  }) {
    final hasRestoFilter = (restaurantId?.trim().isNotEmpty == true) ||
        (restaurantName?.trim().isNotEmpty == true);

    final filteredBanners = hasRestoFilter
        ? banners
            .where((b) => bannerConcernsRestaurant(
                  b,
                  restaurantId: restaurantId ?? '',
                  restaurantName: restaurantName,
                ))
            .toList()
        : banners.toList();

    final matchingBannerIds = filteredBanners.map((b) => b.id).toSet();
    final buckets = <String, _MutableBannerBucket>{};

    int activeCount = 0;
    final refNow = now ?? DateTime.now();
    for (final b in filteredBanners) {
      if (b.scheduleStatus(refNow) == CarouselScheduleStatus.active) {
        activeCount++;
      }
      buckets[b.id] = _MutableBannerBucket(
        bannerId: b.id,
        bannerTitle: b.title.trim().isNotEmpty ? b.title.trim() : '(Sans titre)',
        placement: b.placement,
        restaurantId: resolveBannerRestaurantId(b),
        isSponsored: b.isSponsored,
        banner: b,
      );
    }

    final startDay = startDate != null
        ? DateTime(startDate.year, startDate.month, startDate.day)
        : null;
    final endDay = endDate != null
        ? DateTime(endDate.year, endDate.month, endDate.day)
        : null;

    int totalImpressions = 0;
    int totalClicks = 0;
    final allViewers = <String>{};
    final allClickers = <String>{};

    for (final event in events) {
      if (event.eventType != BannerAnalyticsEventTypes.eventType) continue;
      if (event.eventAction != BannerAnalyticsEventTypes.actionImpression &&
          event.eventAction != BannerAnalyticsEventTypes.actionClick) {
        continue;
      }

      final eventDay = DateTime(
        event.timestamp.year,
        event.timestamp.month,
        event.timestamp.day,
      );
      if (startDay != null && eventDay.isBefore(startDay)) continue;
      if (endDay != null && eventDay.isAfter(endDay)) continue;

      if (hasRestoFilter &&
          !eventConcernsRestaurant(
            event,
            restaurantId: restaurantId ?? '',
            restaurantName: restaurantName,
            matchingBannerIds: matchingBannerIds,
          )) {
        continue;
      }

      final bannerId = (event.eventData['bannerId'] ?? '').toString().trim();
      if (bannerId.isEmpty) continue;

      final bucket = buckets.putIfAbsent(
        bannerId,
        () => _MutableBannerBucket(
          bannerId: bannerId,
          bannerTitle: (event.eventData['bannerTitle'] ?? '').toString().trim().isNotEmpty
              ? event.eventData['bannerTitle'].toString().trim()
              : 'Bannière supprimée',
          placement: _parsePlacement(event.eventData['placement']),
          restaurantId:
              (event.eventData['restaurantId'] ?? '').toString().trim().isNotEmpty
                  ? event.eventData['restaurantId'].toString().trim()
                  : null,
          isSponsored: event.eventData['isSponsored'] == true,
        ),
      );

      final visitorKey = _resolveVisitorKey(event);
      if (event.eventAction == BannerAnalyticsEventTypes.actionImpression) {
        bucket.impressions++;
        bucket.viewerIds.add(visitorKey);
        totalImpressions++;
        allViewers.add(visitorKey);
      } else {
        bucket.clicks++;
        bucket.clickerIds.add(visitorKey);
        totalClicks++;
        allClickers.add(visitorKey);
      }

      if (bucket.lastInteractionAt == null ||
          event.timestamp.isAfter(bucket.lastInteractionAt!)) {
        bucket.lastInteractionAt = event.timestamp;
      }
    }

    final metrics = buckets.values
        .map(
          (b) => BannerKpiMetrics(
            bannerId: b.bannerId,
            bannerTitle: b.bannerTitle,
            placement: b.placement,
            restaurantId: b.restaurantId,
            isSponsored: b.isSponsored,
            impressions: b.impressions,
            clicks: b.clicks,
            uniqueViewers: b.viewerIds.length,
            uniqueClickers: b.clickerIds.length,
            lastInteractionAt: b.lastInteractionAt,
            banner: b.banner,
          ),
        )
        .toList();

    metrics.sort((a, b) {
      final clickCmp = b.clicks.compareTo(a.clicks);
      if (clickCmp != 0) return clickCmp;
      final impCmp = b.impressions.compareTo(a.impressions);
      if (impCmp != 0) return impCmp;
      return a.bannerTitle.toLowerCase().compareTo(b.bannerTitle.toLowerCase());
    });

    return BannerKpiSummary(
      totalImpressions: totalImpressions,
      totalClicks: totalClicks,
      uniqueViewers: allViewers.length,
      uniqueClickers: allClickers.length,
      activeBannersCount: activeCount,
      perBanner: metrics,
    );
  }
}
