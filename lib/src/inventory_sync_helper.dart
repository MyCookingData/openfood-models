import 'menu_formula_model.dart';
import 'product_model.dart';

/// Utilitaires purs pour synchroniser l'état des stocks (`inventory_items`)
/// avec les options de produits (`ProductModifierGroup`) et de menus (`MenuTypeModel`).
class InventorySyncHelper {
  static String normalizeName(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static bool _matchesInventoryItem(
    ProductModifierOption opt, {
    required String inventoryItemId,
    required String normalizedItemName,
  }) {
    final linked = opt.linkedInventoryItemId?.trim() ?? '';
    if (linked.isNotEmpty) {
      return linked == inventoryItemId;
    }
    return normalizedItemName.isNotEmpty &&
        normalizeName(opt.name) == normalizedItemName;
  }

  /// Met à jour [isAvailable] et répare au passage [linkedInventoryItemId]
  /// pour toute option correspondant à [inventoryItemId] ou (si non liée) à [inventoryItemName].
  static ({
    List<ProductModifierGroup> groups,
    bool changed,
    int updatedCount,
  }) applyAvailabilityToGroups(
    List<ProductModifierGroup> groups, {
    required String inventoryItemId,
    required String inventoryItemName,
    required bool isAvailable,
  }) {
    final normTarget = normalizeName(inventoryItemName);
    bool changed = false;
    int updatedCount = 0;
    final List<ProductModifierGroup> updatedGroups = [];

    for (final group in groups) {
      final List<ProductModifierOption> updatedOptions = [];
      for (final opt in group.options) {
        if (_matchesInventoryItem(
          opt,
          inventoryItemId: inventoryItemId,
          normalizedItemName: normTarget,
        )) {
          final needsUpdate = opt.isAvailable != isAvailable ||
              opt.linkedInventoryItemId != inventoryItemId;
          if (needsUpdate) {
            changed = true;
            updatedCount++;
          }
          updatedOptions.add(
            ProductModifierOption(
              id: opt.id,
              name: opt.name,
              extraPrice: opt.extraPrice,
              isAvailable: isAvailable,
              linkedInventoryItemId: inventoryItemId,
            ),
          );
        } else {
          updatedOptions.add(
            ProductModifierOption(
              id: opt.id,
              name: opt.name,
              extraPrice: opt.extraPrice,
              isAvailable: opt.isAvailable,
              linkedInventoryItemId: opt.linkedInventoryItemId,
            ),
          );
        }
      }
      updatedGroups.add(
        ProductModifierGroup(
          id: group.id,
          name: group.name,
          minSelections: group.minSelections,
          maxSelections: group.maxSelections,
          options: updatedOptions,
        ),
      );
    }

    return (groups: updatedGroups, changed: changed, updatedCount: updatedCount);
  }

  /// Propage la disponibilité d'un article d'inventaire à tous les types de menus d'un restaurant.
  static ({
    List<MenuTypeModel> menuTypes,
    bool changed,
    int updatedCount,
  }) applyAvailabilityToMenuTypes(
    List<MenuTypeModel> menuTypes, {
    required String inventoryItemId,
    required String inventoryItemName,
    required bool isAvailable,
  }) {
    bool changed = false;
    int updatedCount = 0;
    final List<MenuTypeModel> updatedMenuTypes = [];

    for (final mt in menuTypes) {
      final res = applyAvailabilityToGroups(
        mt.contentGroups,
        inventoryItemId: inventoryItemId,
        inventoryItemName: inventoryItemName,
        isAvailable: isAvailable,
      );
      if (res.changed) {
        changed = true;
        updatedCount += res.updatedCount;
      }
      updatedMenuTypes.add(mt.copyWith(contentGroups: res.groups));
    }

    return (
      menuTypes: updatedMenuTypes,
      changed: changed,
      updatedCount: updatedCount,
    );
  }

  /// Supprime les références orphelines vers un article d'inventaire supprimé dans les groupes d'options.
  static ({
    List<ProductModifierGroup> groups,
    bool changed,
  }) unlinkInventoryItemFromGroups(
    List<ProductModifierGroup> groups,
    String inventoryItemId,
  ) {
    bool changed = false;
    final List<ProductModifierGroup> updatedGroups = [];

    for (final group in groups) {
      final List<ProductModifierOption> updatedOptions = [];
      for (final opt in group.options) {
        if (opt.linkedInventoryItemId == inventoryItemId) {
          changed = true;
          updatedOptions.add(
            ProductModifierOption(
              id: opt.id,
              name: opt.name,
              extraPrice: opt.extraPrice,
              isAvailable: opt.isAvailable,
              linkedInventoryItemId: null,
            ),
          );
        } else {
          updatedOptions.add(
            ProductModifierOption(
              id: opt.id,
              name: opt.name,
              extraPrice: opt.extraPrice,
              isAvailable: opt.isAvailable,
              linkedInventoryItemId: opt.linkedInventoryItemId,
            ),
          );
        }
      }
      updatedGroups.add(
        ProductModifierGroup(
          id: group.id,
          name: group.name,
          minSelections: group.minSelections,
          maxSelections: group.maxSelections,
          options: updatedOptions,
        ),
      );
    }

    return (groups: updatedGroups, changed: changed);
  }

  /// Supprime les références orphelines vers un article d'inventaire supprimé dans les types de menus.
  static ({
    List<MenuTypeModel> menuTypes,
    bool changed,
  }) unlinkInventoryItemFromMenuTypes(
    List<MenuTypeModel> menuTypes,
    String inventoryItemId,
  ) {
    bool changed = false;
    final List<MenuTypeModel> updatedMenuTypes = [];

    for (final mt in menuTypes) {
      final res = unlinkInventoryItemFromGroups(mt.contentGroups, inventoryItemId);
      if (res.changed) {
        changed = true;
      }
      updatedMenuTypes.add(mt.copyWith(contentGroups: res.groups));
    }

    return (menuTypes: updatedMenuTypes, changed: changed);
  }

  /// Compte combien de types de menus utilisent cet article d'inventaire.
  static int countMenuTypesUsingItem(
    List<MenuTypeModel> menuTypes, {
    required String inventoryItemId,
    required String inventoryItemName,
  }) {
    final normTarget = normalizeName(inventoryItemName);
    int count = 0;
    for (final mt in menuTypes) {
      final used = mt.contentGroups.any(
        (g) => g.options.any(
          (opt) => _matchesInventoryItem(
            opt,
            inventoryItemId: inventoryItemId,
            normalizedItemName: normTarget,
          ),
        ),
      );
      if (used) count++;
    }
    return count;
  }
}
