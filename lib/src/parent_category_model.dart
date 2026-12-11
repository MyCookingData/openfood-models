import 'category_model.dart';

/// Catégorie "mère" affichée dans le sélecteur horizontal Explorer de l'app mobile
/// (ex: Grillades, Pizza, Burger, Boissons...).
class AppParentCategory {
  final String id;
  final String name;
  final String iconKey;
  final int order;
  final bool isActive;

  const AppParentCategory({
    required this.id,
    required this.name,
    this.iconKey = 'restaurant_menu',
    this.order = 0,
    this.isActive = true,
  });

  AppParentCategory copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? order,
    bool? isActive,
  }) {
    return AppParentCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      order: order ?? this.order,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'order': order,
        'isActive': isActive,
      };

  factory AppParentCategory.fromJson(Map<String, dynamic> json) {
    final rawOrder = json['order'];
    final int parsedOrder = rawOrder is num ? rawOrder.toInt() : 0;
    return AppParentCategory(
      id: (json['id'] ?? '').toString().trim(),
      name: (json['name'] ?? '').toString().trim(),
      iconKey: (json['iconKey'] ?? 'restaurant_menu').toString().trim().isEmpty
          ? 'restaurant_menu'
          : (json['iconKey'] ?? 'restaurant_menu').toString().trim(),
      order: parsedOrder,
      isActive: json['isActive'] != false,
    );
  }
}

/// Configuration globale des catégories mères stockée dans `settings/app_parent_categories`.
class AppParentCategoriesConfig {
  static const String firestoreDocId = 'app_parent_categories';

  final List<AppParentCategory> items;

  const AppParentCategoriesConfig({this.items = const []});

  static List<AppParentCategory> get defaultItems => const [
        AppParentCategory(
          id: 'grillades',
          name: 'Grillades',
          iconKey: 'outdoor_grill',
          order: 0,
        ),
        AppParentCategory(
          id: 'poisson',
          name: 'Poisson',
          iconKey: 'set_meal',
          order: 1,
        ),
        AppParentCategory(
          id: 'pasta',
          name: 'Pasta',
          iconKey: 'dinner_dining',
          order: 2,
        ),
        AppParentCategory(
          id: 'pizza',
          name: 'Pizza',
          iconKey: 'local_pizza',
          order: 3,
        ),
        AppParentCategory(
          id: 'burger',
          name: 'Burger',
          iconKey: 'lunch_dining',
          order: 4,
        ),
        AppParentCategory(
          id: 'boissons',
          name: 'Boissons',
          iconKey: 'local_drink',
          order: 5,
        ),
      ];

  static AppParentCategoriesConfig get defaults =>
      AppParentCategoriesConfig(items: defaultItems);

  List<AppParentCategory> get orderedItems {
    final list = List<AppParentCategory>.from(items)
      ..sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  List<AppParentCategory> get activeItems =>
      orderedItems.where((c) => c.isActive && c.name.isNotEmpty).toList();

  Map<String, dynamic> toJson() => {
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory AppParentCategoriesConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    final raw = json['items'];
    if (raw is! List || raw.isEmpty) return defaults;

    final parsed = raw
        .whereType<Map>()
        .map((e) => AppParentCategory.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.id.isNotEmpty && e.name.isNotEmpty)
        .toList();

    if (parsed.isEmpty) return defaults;
    return AppParentCategoriesConfig(items: parsed);
  }
}

/// Résolution des catégories de plats associées à une catégorie mère du sélecteur de l'app.
class ParentCategoryMatchHelper {
  static String normalizeKey(String raw) {
    final lower = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (lower.isEmpty) return '';
    return lower
        .replaceAll(RegExp(r'[àáâãä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll('œ', 'oe')
        .replaceAll('æ', 'ae');
  }

  static Set<String> matchingNormalizedDishCategories({
    AppParentCategory? parent,
    String? fallbackCategoryName,
    required List<CategoryModel> allDishCategories,
  }) {
    final Set<String> result = {};

    if (parent != null) {
      final pid = parent.id.trim();
      final pNameNorm = normalizeKey(parent.name);
      if (pNameNorm.isNotEmpty) result.add(pNameNorm);
      final pIdNorm = normalizeKey(pid);
      if (pIdNorm.isNotEmpty) result.add(pIdNorm);

      for (final cat in allDishCategories) {
        if (cat.parentCategoryIds.any((id) => normalizeKey(id) == pIdNorm)) {
          final cNameNorm = normalizeKey(cat.name);
          final cIdNorm = normalizeKey(cat.id);
          if (cNameNorm.isNotEmpty) result.add(cNameNorm);
          if (cIdNorm.isNotEmpty) result.add(cIdNorm);
        }
      }
    }

    final fb = normalizeKey(fallbackCategoryName ?? '');
    if (fb.isNotEmpty) {
      result.add(fb);
      if (parent == null) {
        for (final cat in allDishCategories) {
          if (cat.parentCategoryIds.any((id) => normalizeKey(id) == fb) ||
              normalizeKey(cat.name) == fb ||
              normalizeKey(cat.id) == fb) {
            final cNameNorm = normalizeKey(cat.name);
            final cIdNorm = normalizeKey(cat.id);
            if (cNameNorm.isNotEmpty) result.add(cNameNorm);
            if (cIdNorm.isNotEmpty) result.add(cIdNorm);
          }
        }
      }
    }

    return result;
  }

  static bool matchesProductCategory(
    String productCategory, {
    AppParentCategory? parent,
    String? fallbackCategoryName,
    required List<CategoryModel> allDishCategories,
  }) {
    return matchesProductCategories(
      [productCategory],
      parent: parent,
      fallbackCategoryName: fallbackCategoryName,
      allDishCategories: allDishCategories,
    );
  }

  static bool matchesProductCategories(
    Iterable<String> productCategoryCandidates, {
    AppParentCategory? parent,
    String? fallbackCategoryName,
    required List<CategoryModel> allDishCategories,
  }) {
    final allowed = matchingNormalizedDishCategories(
      parent: parent,
      fallbackCategoryName: fallbackCategoryName,
      allDishCategories: allDishCategories,
    );
    if (allowed.isEmpty) return false;
    for (final candidate in productCategoryCandidates) {
      final prodNorm = normalizeKey(candidate);
      if (prodNorm.isNotEmpty && allowed.contains(prodNorm)) {
        return true;
      }
    }
    return false;
  }
}
