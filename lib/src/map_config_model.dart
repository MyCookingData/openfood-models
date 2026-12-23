import 'package:cloud_firestore/cloud_firestore.dart';

enum MapTileProviderType { osm, carto, maptiler, stadia, mapbox, custom }

extension MapTileProviderTypeLabel on MapTileProviderType {
  String get displayName {
    switch (this) {
      case MapTileProviderType.osm:
        return 'OpenStreetMap (Gratuit — sans clé API)';
      case MapTileProviderType.carto:
        return 'CARTO Basemaps (Clé API gratuite sur carto.com/basemaps/apikey)';
      case MapTileProviderType.maptiler:
        return 'MapTiler (Clé API)';
      case MapTileProviderType.stadia:
        return 'Stadia Maps (Clé API)';
      case MapTileProviderType.mapbox:
        return 'Mapbox (Access Token)';
      case MapTileProviderType.custom:
        return 'URL personnalisée (Template {z}/{x}/{y})';
    }
  }

  String get shortName {
    switch (this) {
      case MapTileProviderType.osm:
        return 'OpenStreetMap';
      case MapTileProviderType.carto:
        return 'CARTO';
      case MapTileProviderType.maptiler:
        return 'MapTiler';
      case MapTileProviderType.stadia:
        return 'Stadia Maps';
      case MapTileProviderType.mapbox:
        return 'Mapbox';
      case MapTileProviderType.custom:
        return 'Personnalisé';
    }
  }
}

class ResolvedMapTileSpec {
  final String urlTemplate;
  final List<String> subdomains;
  final bool supportsRetina;
  final bool needsDarkColorFilter;
  final bool isFallbackToOsm;
  final String attribution;

  const ResolvedMapTileSpec({
    required this.urlTemplate,
    this.subdomains = const [],
    this.supportsRetina = false,
    this.needsDarkColorFilter = false,
    this.isFallbackToOsm = false,
    this.attribution = '© OpenStreetMap contributors',
  });
}

class MapConfigModel {
  static const String firestoreDocId = 'map_config';
  static const String osmUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String defaultUserAgent =
      'OpenFoodApp/1.0 (https://openfood.fr; contact@cookingdata.fr)';

  final MapTileProviderType provider;
  final String apiKey;
  final String customLightUrlTemplate;
  final String customDarkUrlTemplate;
  final DateTime? updatedAt;
  final String updatedBy;

  const MapConfigModel({
    this.provider = MapTileProviderType.osm,
    this.apiKey = '',
    this.customLightUrlTemplate = '',
    this.customDarkUrlTemplate = '',
    this.updatedAt,
    this.updatedBy = '',
  });

  factory MapConfigModel.defaults() => const MapConfigModel(
        provider: MapTileProviderType.osm,
        apiKey: '',
      );

  bool get requiresApiKey =>
      provider == MapTileProviderType.carto ||
      provider == MapTileProviderType.maptiler ||
      provider == MapTileProviderType.stadia ||
      provider == MapTileProviderType.mapbox;

  bool get hasApiKey => apiKey.trim().isNotEmpty;

  ResolvedMapTileSpec resolveTileSpec({required bool dark}) {
    final trimmedKey = apiKey.trim();
    final encodedKey = Uri.encodeQueryComponent(trimmedKey);

    switch (provider) {
      case MapTileProviderType.osm:
        return ResolvedMapTileSpec(
          urlTemplate: osmUrlTemplate,
          subdomains: const [],
          supportsRetina: false,
          needsDarkColorFilter: dark,
          isFallbackToOsm: false,
          attribution: '© OpenStreetMap contributors',
        );
      case MapTileProviderType.carto:
        if (trimmedKey.isEmpty) {
          return ResolvedMapTileSpec(
            urlTemplate: osmUrlTemplate,
            subdomains: const [],
            supportsRetina: false,
            needsDarkColorFilter: dark,
            isFallbackToOsm: true,
            attribution: '© OpenStreetMap contributors',
          );
        }
        return ResolvedMapTileSpec(
          urlTemplate: dark
              ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png?key=$encodedKey'
              : 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png?key=$encodedKey',
          subdomains: const ['a', 'b', 'c', 'd'],
          supportsRetina: true,
          needsDarkColorFilter: false,
          isFallbackToOsm: false,
          attribution: '© OpenStreetMap © CARTO',
        );
      case MapTileProviderType.maptiler:
        if (trimmedKey.isEmpty) {
          return ResolvedMapTileSpec(
            urlTemplate: osmUrlTemplate,
            subdomains: const [],
            supportsRetina: false,
            needsDarkColorFilter: dark,
            isFallbackToOsm: true,
            attribution: '© OpenStreetMap contributors',
          );
        }
        return ResolvedMapTileSpec(
          urlTemplate: dark
              ? 'https://api.maptiler.com/maps/streets-v2-dark/256/{z}/{x}/{y}{r}.png?key=$encodedKey'
              : 'https://api.maptiler.com/maps/streets-v2/256/{z}/{x}/{y}{r}.png?key=$encodedKey',
          subdomains: const [],
          supportsRetina: true,
          needsDarkColorFilter: false,
          isFallbackToOsm: false,
          attribution: '© MapTiler © OpenStreetMap',
        );
      case MapTileProviderType.stadia:
        if (trimmedKey.isEmpty) {
          return ResolvedMapTileSpec(
            urlTemplate: osmUrlTemplate,
            subdomains: const [],
            supportsRetina: false,
            needsDarkColorFilter: dark,
            isFallbackToOsm: true,
            attribution: '© OpenStreetMap contributors',
          );
        }
        return ResolvedMapTileSpec(
          urlTemplate: dark
              ? 'https://tiles.stadiamaps.com/tiles/alidade_smooth_dark/{z}/{x}/{y}{r}.png?api_key=$encodedKey'
              : 'https://tiles.stadiamaps.com/tiles/osm_bright/{z}/{x}/{y}{r}.png?api_key=$encodedKey',
          subdomains: const [],
          supportsRetina: true,
          needsDarkColorFilter: false,
          isFallbackToOsm: false,
          attribution: '© Stadia Maps © OpenStreetMap',
        );
      case MapTileProviderType.mapbox:
        if (trimmedKey.isEmpty) {
          return ResolvedMapTileSpec(
            urlTemplate: osmUrlTemplate,
            subdomains: const [],
            supportsRetina: false,
            needsDarkColorFilter: dark,
            isFallbackToOsm: true,
            attribution: '© OpenStreetMap contributors',
          );
        }
        return ResolvedMapTileSpec(
          urlTemplate: dark
              ? 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}{r}?access_token=$encodedKey'
              : 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/256/{z}/{x}/{y}{r}?access_token=$encodedKey',
          subdomains: const [],
          supportsRetina: true,
          needsDarkColorFilter: false,
          isFallbackToOsm: false,
          attribution: '© Mapbox © OpenStreetMap',
        );
      case MapTileProviderType.custom:
        final lightTpl = customLightUrlTemplate.trim();
        final darkTpl = customDarkUrlTemplate.trim();
        final chosen = (dark && darkTpl.isNotEmpty) ? darkTpl : lightTpl;
        if (chosen.isEmpty) {
          return ResolvedMapTileSpec(
            urlTemplate: osmUrlTemplate,
            subdomains: const [],
            supportsRetina: false,
            needsDarkColorFilter: dark,
            isFallbackToOsm: true,
            attribution: '© OpenStreetMap contributors',
          );
        }
        final resolved = chosen.replaceAll('{apiKey}', encodedKey);
        return ResolvedMapTileSpec(
          urlTemplate: resolved,
          subdomains:
              resolved.contains('{s}') ? const ['a', 'b', 'c'] : const [],
          supportsRetina: resolved.contains('{r}'),
          needsDarkColorFilter: dark && darkTpl.isEmpty,
          isFallbackToOsm: false,
          attribution: '© OpenStreetMap contributors',
        );
    }
  }

  String previewTileUrl({
    required bool dark,
    int z = 13,
    int x = 2706,
    int y = 3763,
  }) {
    final spec = resolveTileSpec(dark: dark);
    return spec.urlTemplate
        .replaceAll('{s}', spec.subdomains.isNotEmpty ? spec.subdomains.first : '')
        .replaceAll('{r}', '')
        .replaceAll('{z}', '$z')
        .replaceAll('{x}', '$x')
        .replaceAll('{y}', '$y');
  }

  MapConfigModel copyWith({
    MapTileProviderType? provider,
    String? apiKey,
    String? customLightUrlTemplate,
    String? customDarkUrlTemplate,
    DateTime? updatedAt,
    String? updatedBy,
  }) {
    return MapConfigModel(
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      customLightUrlTemplate:
          customLightUrlTemplate ?? this.customLightUrlTemplate,
      customDarkUrlTemplate:
          customDarkUrlTemplate ?? this.customDarkUrlTemplate,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'provider': provider.name,
        'apiKey': apiKey.trim(),
        'customLightUrlTemplate': customLightUrlTemplate.trim(),
        'customDarkUrlTemplate': customDarkUrlTemplate.trim(),
        'updatedAt':
            updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
        'updatedBy': updatedBy,
      };

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory MapConfigModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return MapConfigModel.defaults();
    final providerRaw = (json['provider'] ?? '').toString().trim().toLowerCase();
    final provider = MapTileProviderType.values.firstWhere(
      (p) => p.name == providerRaw,
      orElse: () => MapTileProviderType.osm,
    );
    return MapConfigModel(
      provider: provider,
      apiKey: (json['apiKey'] ?? '').toString().trim(),
      customLightUrlTemplate:
          (json['customLightUrlTemplate'] ?? '').toString().trim(),
      customDarkUrlTemplate:
          (json['customDarkUrlTemplate'] ?? '').toString().trim(),
      updatedAt: _parseDate(json['updatedAt']),
      updatedBy: (json['updatedBy'] ?? '').toString().trim(),
    );
  }

  factory MapConfigModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data();
    if (data is Map<String, dynamic>) {
      return MapConfigModel.fromJson(data);
    }
    return MapConfigModel.defaults();
  }
}
