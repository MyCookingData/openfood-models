import 'product_model.dart';

/// Helpers to consistently order restaurant menu categories and products
/// across the admin, restaurateur, and customer mobile apps.
class MenuOrderHelper {
  /// Sorts menu categories using:
  /// 1. Explicit per-restaurant order (`restaurantCategoryOrder`)
  /// 2. Global category order (`globalCategoryOrder` from `categories.order`)
  /// 3. Case-insensitive alphabetical fallback
  static List<String> sortCategories(
    Iterable<String> categories, {
    List<String> restaurantCategoryOrder = const [],
    Map<String, int> globalCategoryOrder = const {},
  }) {
    final List<String> unique = [];
    final Set<String> seen = {};
    for (final category in categories) {
      if (seen.add(category)) {
        unique.add(category);
      }
    }

    final Map<String, int> exactRestoRank = {};
    final Map<String, int> lowerRestoRank = {};
    for (int i = 0; i < restaurantCategoryOrder.length; i++) {
      final name = restaurantCategoryOrder[i];
      exactRestoRank.putIfAbsent(name, () => i);
      lowerRestoRank.putIfAbsent(name.trim().toLowerCase(), () => i);
    }

    final Map<String, int> exactGlobalRank = {};
    final Map<String, int> lowerGlobalRank = {};
    globalCategoryOrder.forEach((name, order) {
      exactGlobalRank.putIfAbsent(name, () => order);
      lowerGlobalRank.putIfAbsent(name.trim().toLowerCase(), () => order);
    });

    int? restoRank(String c) =>
        exactRestoRank[c] ?? lowerRestoRank[c.trim().toLowerCase()];

    int? globalRank(String c) =>
        exactGlobalRank[c] ?? lowerGlobalRank[c.trim().toLowerCase()];

    int tierOf(String c) {
      if (restoRank(c) != null) return 0;
      if (globalRank(c) != null) return 1;
      return 2;
    }

    unique.sort((a, b) {
      final tierA = tierOf(a);
      final tierB = tierOf(b);
      if (tierA != tierB) return tierA.compareTo(tierB);

      if (tierA == 0) {
        final cmp = restoRank(a)!.compareTo(restoRank(b)!);
        if (cmp != 0) return cmp;
      } else if (tierA == 1) {
        final cmp = globalRank(a)!.compareTo(globalRank(b)!);
        if (cmp != 0) return cmp;
      }

      final lowerCmp = a.toLowerCase().compareTo(b.toLowerCase());
      if (lowerCmp != 0) return lowerCmp;
      return a.compareTo(b);
    });

    return unique;
  }

  /// Sorts products within a category: explicit `sortOrder` first (ascending),
  /// followed by legacy unordered products (`null`) sorted by name (then id).
  static List<T> sortProducts<T>(
    Iterable<T> products, {
    required int? Function(T) getSortOrder,
    required String Function(T) getName,
    String Function(T)? getId,
  }) {
    final List<T> list = List<T>.from(products);
    list.sort((a, b) {
      final orderA = getSortOrder(a);
      final orderB = getSortOrder(b);

      if ((orderA == null) != (orderB == null)) {
        return orderA != null ? -1 : 1;
      }
      if (orderA != null && orderB != null && orderA != orderB) {
        return orderA.compareTo(orderB);
      }

      final nameA = getName(a);
      final nameB = getName(b);
      final lowerCmp = nameA.toLowerCase().compareTo(nameB.toLowerCase());
      if (lowerCmp != 0) return lowerCmp;

      final nameCmp = nameA.compareTo(nameB);
      if (nameCmp != 0) return nameCmp;

      if (getId != null) {
        return getId(a).compareTo(getId(b));
      }
      return 0;
    });
    return list;
  }

  /// Convenience wrapper for [ProductModel] lists.
  static List<ProductModel> sortProductModels(Iterable<ProductModel> products) {
    return sortProducts<ProductModel>(
      products,
      getSortOrder: (p) => p.sortOrder,
      getName: (p) => p.name,
      getId: (p) => p.id,
    );
  }

  /// Computes the `sortOrder` for a newly added or duplicated product in a
  /// category. Returns `0` for empty categories, `max + 1` when every existing
  /// product already has a `sortOrder`, or `null` when legacy unordered items
  /// exist so the new product does not jump ahead of them.
  static int? nextSortOrderForCategory(Iterable<ProductModel> categoryProducts) {
    int? maxOrder;
    for (final product in categoryProducts) {
      final order = product.sortOrder;
      if (order == null) return null;
      if (maxOrder == null || order > maxOrder) {
        maxOrder = order;
      }
    }
    return maxOrder == null ? 0 : maxOrder + 1;
  }
}
