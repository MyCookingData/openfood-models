import 'product_model.dart';

class MenuPricingModes {
  static const String fixedAmount = 'fixed_amount';
  static const String percentage = 'percentage';

  static String normalize(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == percentage || v == 'percent' || v == '%') {
      return percentage;
    }
    return fixedAmount;
  }
}

class MenuRoundingModes {
  static const String none = 'none';
  static const String end49 = '0.49';
  static const String end99 = '0.99';
  static const String end49Or99 = '0.49_or_0.99';

  static String normalize(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == end49 || v == '49') return end49;
    if (v == end99 || v == '99') return end99;
    if (v == end49Or99 || v == '49_99') return end49Or99;
    return none;
  }
}

/// Définit un type de menu configurable au niveau d'un restaurant (ex: Menu Classique, Menu XL).
class MenuTypeModel {
  String id;
  String name;
  String description;
  List<ProductModifierGroup> contentGroups;
  String pricingMode;
  double pricingValue;
  String roundingMode;
  bool isActive;

  MenuTypeModel({
    required this.id,
    required this.name,
    this.description = '',
    this.contentGroups = const [],
    this.pricingMode = MenuPricingModes.fixedAmount,
    this.pricingValue = 0.0,
    this.roundingMode = MenuRoundingModes.none,
    this.isActive = true,
  });

  static double round2(double value) => (value * 100).round() / 100.0;

  static double round6(double value) => (value * 1000000).round() / 1000000.0;

  /// Applique l'arrondi psychologique (,49 / ,99 / ,49 ou ,99) tout en respectant [minFloor].
  static double applyRounding(
    double rawPrice,
    String roundingMode, {
    double minFloor = 0.0,
  }) {
    final normalized = MenuRoundingModes.normalize(roundingMode);
    final safeRaw = rawPrice < 0 ? 0.0 : rawPrice;
    final safeFloor = minFloor < 0 ? 0.0 : minFloor;

    if (normalized == MenuRoundingModes.none) {
      final rounded = round2(safeRaw);
      return rounded < safeFloor ? round2(safeFloor) : rounded;
    }

    final List<double> endings = switch (normalized) {
      MenuRoundingModes.end49 => const [0.49],
      MenuRoundingModes.end99 => const [0.99],
      MenuRoundingModes.end49Or99 => const [0.49, 0.99],
      _ => const [],
    };

    final int minWhole = (safeFloor.floor() - 1).clamp(0, 100000);
    final int centerWhole = safeRaw.floor();
    final int startWhole = (centerWhole - 2 < minWhole) ? minWhole : (centerWhole - 2);
    final int endWhole = (centerWhole > safeFloor.floor() ? centerWhole : safeFloor.floor()) + 3;

    double? bestCandidate;
    double bestDiff = double.infinity;

    for (int whole = startWhole; whole <= endWhole; whole++) {
      for (final ending in endings) {
        final candidate = round2(whole + ending);
        if (candidate + 1e-6 < safeFloor) continue;
        final diff = (candidate - safeRaw).abs();
        if (bestCandidate == null ||
            diff < bestDiff - 1e-9 ||
            ((diff - bestDiff).abs() <= 1e-9 && candidate > bestCandidate)) {
          bestCandidate = candidate;
          bestDiff = diff;
        }
      }
    }

    return bestCandidate ?? round2(safeRaw < safeFloor ? safeFloor : safeRaw);
  }

  /// Calcule le prix TTC du produit transformé en ce menu (priorité à [customMenuPriceTTC] si renseigné).
  double computeMenuPriceTTC(
    double basePriceTTC, {
    double? customMenuPriceTTC,
  }) {
    if (customMenuPriceTTC != null && customMenuPriceTTC > 0) {
      return round2(customMenuPriceTTC);
    }

    final double safeBase = basePriceTTC < 0 ? 0.0 : basePriceTTC;
    final String mode = MenuPricingModes.normalize(pricingMode);
    final double rawTotal = mode == MenuPricingModes.percentage
        ? safeBase * (1.0 + pricingValue / 100.0)
        : safeBase + pricingValue;

    return applyRounding(
      rawTotal,
      roundingMode,
      minFloor: pricingValue >= 0 ? safeBase : 0.0,
    );
  }

  /// Calcule le supplément HT à ajouter au produit seul pour atteindre exactement le prix menu TTC.
  double computeMenuDeltaHT({
    required double basePriceHT,
    required double vatRate,
    double? customMenuPriceTTC,
  }) {
    final double vatFactor = 1.0 + (vatRate < 0 ? 0.0 : vatRate) / 100.0;
    final double basePriceTTC = round2(basePriceHT * vatFactor);
    final double targetTTC = computeMenuPriceTTC(
      basePriceTTC,
      customMenuPriceTTC: customMenuPriceTTC,
    );
    final double targetHT = targetTTC / vatFactor;
    return round6(targetHT - basePriceHT);
  }

  MenuTypeModel copyWith({
    String? id,
    String? name,
    String? description,
    List<ProductModifierGroup>? contentGroups,
    String? pricingMode,
    double? pricingValue,
    String? roundingMode,
    bool? isActive,
  }) {
    return MenuTypeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      contentGroups: contentGroups ??
          this.contentGroups
              .map((g) => ProductModifierGroup.fromJson(g.toJson()))
              .toList(),
      pricingMode: pricingMode ?? this.pricingMode,
      pricingValue: pricingValue ?? this.pricingValue,
      roundingMode: roundingMode ?? this.roundingMode,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'contentGroups': contentGroups.map((e) => e.toJson()).toList(),
        'pricingMode': MenuPricingModes.normalize(pricingMode),
        'pricingValue': round2(pricingValue),
        'roundingMode': MenuRoundingModes.normalize(roundingMode),
        'isActive': isActive,
      };

  factory MenuTypeModel.fromJson(Map<String, dynamic> json) {
    final rawGroups = json['contentGroups'] as List<dynamic>? ?? const [];
    return MenuTypeModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      contentGroups: rawGroups
          .whereType<Map>()
          .map((e) => ProductModifierGroup.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      pricingMode: MenuPricingModes.normalize(json['pricingMode']?.toString()),
      pricingValue: (json['pricingValue'] as num?)?.toDouble() ?? 0.0,
      roundingMode: MenuRoundingModes.normalize(json['roundingMode']?.toString()),
      isActive: json['isActive'] != false,
    );
  }
}

/// Configuration par produit : active un type de menu et autorise un prix réel saisi à la main.
class ProductMenuOptionConfig {
  final String menuTypeId;
  final bool enabled;
  final double? customMenuPriceTTC;

  const ProductMenuOptionConfig({
    required this.menuTypeId,
    this.enabled = true,
    this.customMenuPriceTTC,
  });

  ProductMenuOptionConfig copyWith({
    String? menuTypeId,
    bool? enabled,
    double? customMenuPriceTTC,
    bool clearCustomPrice = false,
  }) {
    return ProductMenuOptionConfig(
      menuTypeId: menuTypeId ?? this.menuTypeId,
      enabled: enabled ?? this.enabled,
      customMenuPriceTTC: clearCustomPrice ? null : (customMenuPriceTTC ?? this.customMenuPriceTTC),
    );
  }

  Map<String, dynamic> toJson() => {
        'menuTypeId': menuTypeId,
        'enabled': enabled,
        if (customMenuPriceTTC != null && customMenuPriceTTC! > 0)
          'customMenuPriceTTC': MenuTypeModel.round2(customMenuPriceTTC!),
      };

  factory ProductMenuOptionConfig.fromJson(Map<String, dynamic> json) {
    final rawCustom = json['customMenuPriceTTC'];
    double? parsedCustom;
    if (rawCustom is num && rawCustom > 0) {
      parsedCustom = rawCustom.toDouble();
    } else if (rawCustom is String) {
      final p = double.tryParse(rawCustom.replaceAll(',', '.').trim());
      if (p != null && p > 0) parsedCustom = p;
    }

    return ProductMenuOptionConfig(
      menuTypeId: (json['menuTypeId'] ?? '').toString(),
      enabled: json['enabled'] != false,
      customMenuPriceTTC: parsedCustom,
    );
  }
}
