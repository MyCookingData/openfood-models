import 'menu_formula_model.dart';

class ProductModifierOption {
  String id;
  String name;
  String? linkedInventoryItemId;
  double extraPrice;
  bool isAvailable;

  ProductModifierOption({
    required this.id,
    required this.name,
    this.linkedInventoryItemId,
    this.extraPrice = 0.0,
    this.isAvailable = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'linkedInventoryItemId': linkedInventoryItemId,
        'extraPrice': extraPrice,
        'isAvailable': isAvailable,
      };

  factory ProductModifierOption.fromJson(Map<String, dynamic> json) =>
      ProductModifierOption(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        linkedInventoryItemId: json['linkedInventoryItemId'],
        extraPrice: (json['extraPrice'] as num?)?.toDouble() ?? 0.0,
        isAvailable: json['isAvailable'] ?? true,
      );
}

class ProductModifierGroup {
  String id;
  String name; // e.g. "Choix de la boisson"
  int minSelections;
  int maxSelections;
  List<ProductModifierOption> options;

  ProductModifierGroup({
    required this.id,
    required this.name,
    this.minSelections = 1,
    this.maxSelections = 1,
    this.options = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'minSelections': minSelections,
        'maxSelections': maxSelections,
        'options': options.map((e) => e.toJson()).toList(),
      };

  factory ProductModifierGroup.fromJson(Map<String, dynamic> json) =>
      ProductModifierGroup(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        minSelections: json['minSelections'] ?? 1,
        maxSelections: json['maxSelections'] ?? 1,
        options: (json['options'] as List<dynamic>?)
                ?.map((e) => ProductModifierOption.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList() ??
            [],
      );
}

/// Utilitaires purs pour les badges manuels, le contraste de couleur
/// et la déduplication des articles (ex: version seul + version menu).
class ProductBadgeHelper {
  static const List<String> presetColors = [
    '#10B981', // Émeraude
    '#F59E0B', // Ambre
    '#EF4444', // Rouge
    '#3B82F6', // Bleu
    '#A855F7', // Violet
    '#EC4899', // Rose
    '#14B8A6', // Turquoise
    '#1F2937', // Anthracite
  ];

  static String normalizeColorHex(String? raw, {String fallback = '#10B981'}) {
    final cleaned = (raw ?? '').trim().toUpperCase();
    if (cleaned.isEmpty) return '';
    final withHash = cleaned.startsWith('#') ? cleaned : '#$cleaned';
    if (RegExp(r'^#[0-9A-F]{6}$').hasMatch(withHash)) return withHash;
    if (RegExp(r'^#[0-9A-F]{8}$').hasMatch(withHash)) {
      return '#${withHash.substring(3)}';
    }
    return fallback;
  }

  static int parseHexColorInt(String? hex, {int fallback = 0xFF10B981}) {
    final raw = (hex ?? '').trim().toUpperCase().replaceFirst('#', '');
    if (raw.length == 6 && RegExp(r'^[0-9A-F]{6}$').hasMatch(raw)) {
      return int.parse('FF$raw', radix: 16);
    }
    if (raw.length == 8 && RegExp(r'^[0-9A-F]{8}$').hasMatch(raw)) {
      return int.parse(raw, radix: 16);
    }
    return fallback;
  }

  /// Retourne `true` si un texte sombre offre un meilleur contraste sur [hex].
  static bool useDarkTextForHex(String? hex) {
    final argb = parseHexColorInt(hex);
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    final luminance = (0.299 * r) + (0.587 * g) + (0.114 * b);
    return luminance > 170;
  }

  static String _foldAccents(String input) {
    return input
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ýÿ]'), 'y')
        .replaceAll('ç', 'c')
        .replaceAll('œ', 'oe')
        .replaceAll('æ', 'ae');
  }

  static bool _looksLikeMenuVariantName(String raw) {
    final folded = _foldAccents(raw.trim().toLowerCase());
    return RegExp(r'^(menu|formule)\b').hasMatch(folded) ||
        RegExp(r'\b(en menu|\(menu\)|\(formule\))\b').hasMatch(folded);
  }

  /// Normalise le nom de base d'un plat en retirant accents, ponctuation et
  /// mentions "menu" / "formule" / "seul" pour détecter les doublons seul vs menu.
  static String normalizeDishBaseName(String raw) {
    var s = _foldAccents(raw.trim().toLowerCase());
    s = s.replaceAll(RegExp(r'[\(\)\[\]\-_/·•,:;!?\+]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceFirst(RegExp(r'^(menu|formule)\s+'), '');
    s = s.replaceFirst(RegExp(r'\s+(en menu|menu|formule|seul|a la carte)$'), '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  static bool _hasEnabledMenu(ProductModel p) =>
      p.menuConfigs.any((c) => c.enabled);

  static int _dedupePriorityScore(ProductModel p) {
    int score = 0;
    if (_hasEnabledMenu(p)) score += 100;
    if (p.isAvailable) score += 20;
    if (p.isFeatured) score += 10;
    if (p.badgeText.trim().isNotEmpty) score += 5;
    if (p.image.trim().isNotEmpty) score += 2;
    if (!_looksLikeMenuVariantName(p.name)) score += 1;
    return score;
  }

  /// Supprime les doublons d'affichage (même `id`, ou même nom de base au sein d'un
  /// même restaurant lorsqu'une entrée correspond à une variante menu/formule).
  /// Conserve l'ordre initial en plaçant l'entrée la plus complète à la position
  /// du premier doublon rencontré.
  static List<ProductModel> deduplicateProducts(Iterable<ProductModel> products) {
    final seenIds = <String>{};
    final result = <ProductModel>[];
    final indexByKey = <String, int>{};

    for (final product in products) {
      final pid = product.id.trim();
      if (pid.isNotEmpty && !seenIds.add(pid)) {
        continue;
      }

      final restoKey = (product.restaurantId.trim().isNotEmpty
              ? product.restaurantId.trim()
              : (product.restaurantName ?? '').trim())
          .toLowerCase();
      final baseName = normalizeDishBaseName(product.name);
      final isMenuVariant =
          _hasEnabledMenu(product) || _looksLikeMenuVariantName(product.name);

      if (baseName.isNotEmpty && restoKey.isNotEmpty) {
        final key = '$restoKey|$baseName';
        final existingIdx = indexByKey[key];
        if (existingIdx != null) {
          final existing = result[existingIdx];
          final existingIsMenuVariant = _hasEnabledMenu(existing) ||
              _looksLikeMenuVariantName(existing.name);
          // On ne fusionne que si au moins l'une des deux entrées est une variante menu/formule
          // ou si elles ont exactement le même nom normalisé.
          final exactSameName =
              _foldAccents(existing.name.trim().toLowerCase()) ==
                  _foldAccents(product.name.trim().toLowerCase());
          if (isMenuVariant || existingIsMenuVariant || exactSameName) {
            if (_dedupePriorityScore(product) >
                _dedupePriorityScore(existing)) {
              result[existingIdx] = product;
            }
            continue;
          }
        } else {
          indexByKey[key] = result.length;
        }
      }

      result.add(product);
    }

    return result;
  }
}

class ProductModel {
  final String id;
  final String restaurantId;
  final String? restaurantName;
  final String category;
  final String name;
  final String description;
  final String image;
  final double priceHT;
  final double vatRate;

  // Badge 100 % manuel configurable (vide = aucun badge affiché)
  final String badgeText;
  final String badgeColorHex;
  final String badgeTextColorHex;

  // Mise en avant 100 % manuelle
  final bool isFeatured;
  final int? featuredOrder;

  // Gestion des stocks
  final bool isAvailable;
  final String? linkedInventoryItemId;
  final List<ProductModifierGroup> modifierGroups;
  final List<ProductMenuOptionConfig> menuConfigs;
  final bool menuOnly;
  final int? sortOrder;

  ProductModel({
    required this.id,
    required this.restaurantId,
    this.restaurantName,
    required this.category,
    required this.name,
    required this.description,
    required this.image,
    required this.priceHT,
    this.vatRate = 2.1,
    this.badgeText = '',
    this.badgeColorHex = '',
    this.badgeTextColorHex = '',
    this.isFeatured = false,
    this.featuredOrder,
    this.isAvailable = true,
    this.linkedInventoryItemId,
    this.modifierGroups = const [],
    this.menuConfigs = const [],
    this.menuOnly = false,
    this.sortOrder,
  });

  bool get hasManualBadge => badgeText.trim().isNotEmpty;

  ProductModel copyWith({
    String? id,
    String? restaurantId,
    String? restaurantName,
    String? category,
    String? name,
    String? description,
    String? image,
    double? priceHT,
    double? vatRate,
    String? badgeText,
    String? badgeColorHex,
    String? badgeTextColorHex,
    bool? isFeatured,
    int? featuredOrder,
    bool clearFeaturedOrder = false,
    bool? isAvailable,
    String? linkedInventoryItemId,
    bool clearLinkedInventoryItemId = false,
    List<ProductModifierGroup>? modifierGroups,
    List<ProductMenuOptionConfig>? menuConfigs,
    bool? menuOnly,
    int? sortOrder,
    bool clearSortOrder = false,
  }) {
    return ProductModel(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      category: category ?? this.category,
      name: name ?? this.name,
      description: description ?? this.description,
      image: image ?? this.image,
      priceHT: priceHT ?? this.priceHT,
      vatRate: vatRate ?? this.vatRate,
      badgeText: badgeText ?? this.badgeText,
      badgeColorHex: badgeColorHex ?? this.badgeColorHex,
      badgeTextColorHex: badgeTextColorHex ?? this.badgeTextColorHex,
      isFeatured: isFeatured ?? this.isFeatured,
      featuredOrder:
          clearFeaturedOrder ? null : (featuredOrder ?? this.featuredOrder),
      isAvailable: isAvailable ?? this.isAvailable,
      linkedInventoryItemId: clearLinkedInventoryItemId
          ? null
          : (linkedInventoryItemId ?? this.linkedInventoryItemId),
      modifierGroups: modifierGroups ?? this.modifierGroups,
      menuConfigs: menuConfigs ?? this.menuConfigs,
      menuOnly: menuOnly ?? this.menuOnly,
      sortOrder: clearSortOrder ? null : (sortOrder ?? this.sortOrder),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'category': category,
        'name': name,
        'description': description,
        'image': image,
        'priceHT': priceHT,
        'vatRate': vatRate,
        'badgeText': badgeText.trim(),
        'badgeColorHex': ProductBadgeHelper.normalizeColorHex(
          badgeColorHex,
          fallback: '',
        ),
        'badgeTextColorHex': ProductBadgeHelper.normalizeColorHex(
          badgeTextColorHex,
          fallback: '',
        ),
        'isFeatured': isFeatured,
        if (featuredOrder != null) 'featuredOrder': featuredOrder,
        'isAvailable': isAvailable,
        'linkedInventoryItemId': linkedInventoryItemId,
        'modifierGroups': modifierGroups.map((e) => e.toJson()).toList(),
        'menuConfigs': menuConfigs.map((e) => e.toJson()).toList(),
        'menuOnly': menuOnly,
        if (sortOrder != null) 'sortOrder': sortOrder,
      };

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    List<ProductModifierGroup> mGroups = (json['modifierGroups'] as List<dynamic>?)
            ?.map((e) =>
                ProductModifierGroup.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        [];

    if (mGroups.isEmpty && json['optionsTree'] != null) {
      final tree = json['optionsTree'] as List<dynamic>;
      mGroups = tree.map((g) {
        final groupData = Map<String, dynamic>.from(g as Map);
        final title = groupData['title']?.toString() ?? 'Groupe';
        final isRequired = groupData['required'] == true;
        final maxSelections = groupData['max'] as int? ?? 1;
        final choices = (groupData['choices'] as List<dynamic>?) ?? [];

        return ProductModifierGroup(
          id: groupData['id']?.toString() ??
              DateTime.now().millisecondsSinceEpoch.toString(),
          name: title,
          minSelections: isRequired ? 1 : 0,
          maxSelections: maxSelections,
          options: choices.map((c) {
            final cData = Map<String, dynamic>.from(c as Map);
            return ProductModifierOption(
              id: cData['id']?.toString() ??
                  DateTime.now().millisecondsSinceEpoch.toString(),
              name: cData['name']?.toString() ?? 'Option',
              extraPrice: (cData['extraPrice'] as num?)?.toDouble() ?? 0.0,
            );
          }).toList(),
        );
      }).toList();
    }

    return ProductModel(
      id: json['id'] ?? '',
      restaurantId: json['restaurantId'] ?? '',
      restaurantName: json['restaurantName'],
      category: json['category'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      image: (json['image'] ??
              json['imageUrl'] ??
              json['photo'] ??
              json['picture'] ??
              '')
          .toString(),
      priceHT: (json['priceHT'] as num?)?.toDouble() ?? 0.0,
      vatRate: (json['vatRate'] as num?)?.toDouble() ?? 2.1,
      badgeText: (json['badgeText'] ?? '').toString().trim(),
      badgeColorHex: ProductBadgeHelper.normalizeColorHex(
        json['badgeColorHex']?.toString(),
        fallback: '',
      ),
      badgeTextColorHex: ProductBadgeHelper.normalizeColorHex(
        json['badgeTextColorHex']?.toString(),
        fallback: '',
      ),
      isFeatured: json['isFeatured'] == true,
      featuredOrder: (json['featuredOrder'] as num?)?.toInt(),
      isAvailable: json['isAvailable'] ?? true,
      linkedInventoryItemId: json['linkedInventoryItemId'],
      modifierGroups: mGroups,
      menuConfigs: (json['menuConfigs'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) =>
                  ProductMenuOptionConfig.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      menuOnly: json['menuOnly'] == true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ??
          (json['order'] as num?)?.toInt(),
    );
  }
}
