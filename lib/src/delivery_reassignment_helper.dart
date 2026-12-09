import 'package:cloud_firestore/cloud_firestore.dart';
import 'order_model.dart';

/// Étape du cycle de livraison vis-à-vis de la réaffectation Admin.
enum DeliveryReassignmentStage {
  notEligible,
  unassignedReady,
  beforePickup,
  afterPickup,
}

/// Mode cible d'une réaffectation de livraison.
enum DeliveryReassignmentMode {
  returnToPool,
  directDriver,
}

/// Règles métier et construction du payload Firestore pour la réaffectation de livraison.
class DeliveryReassignmentHelper {
  static const int maxHistoryEntries = 30;

  /// Détermine l'état de réaffectation d'une commande.
  static DeliveryReassignmentStage resolveStage(OrderModel order) {
    if (order.isClickAndCollect || order.status == 3 || order.status == 4) {
      return DeliveryReassignmentStage.notEligible;
    }
    if (order.hasAssignedDriver) {
      return order.isPickedUpByDriver
          ? DeliveryReassignmentStage.afterPickup
          : DeliveryReassignmentStage.beforePickup;
    }
    if (order.status == 2) {
      return DeliveryReassignmentStage.unassignedReady;
    }
    return DeliveryReassignmentStage.notEligible;
  }

  /// Construit le payload Firestore atomique d'une réaffectation ou affectation Admin.
  static Map<String, dynamic> buildReassignmentPayload({
    required OrderModel order,
    required DeliveryReassignmentMode mode,
    required bool confirmedAfterPickupWarning,
    required String adminUid,
    String? adminEmail,
    String? reason,
    String? newDriverId,
    String? newDriverName,
    String? newDriverPhone,
    DateTime? now,
  }) {
    if (order.isClickAndCollect || order.status == 3 || order.status == 4) {
      throw ArgumentError(
        'Commande non éligible à la réaffectation (Click & Collect, livrée ou annulée).',
      );
    }

    final cleanAdminUid = adminUid.trim();
    if (cleanAdminUid.isEmpty) {
      throw ArgumentError('Identifiant administrateur requis.');
    }

    final bool isAfterPickup = order.isPickedUpByDriver;
    final cleanReason = (reason ?? '').trim();

    if (isAfterPickup) {
      if (!confirmedAfterPickupWarning) {
        throw ArgumentError(
          'Confirmation explicite requise pour réaffecter une commande déjà récupérée au restaurant.',
        );
      }
      if (cleanReason.isEmpty) {
        throw ArgumentError(
          'Un motif est obligatoire pour réaffecter une commande déjà récupérée au restaurant.',
        );
      }
    }

    final previousDriverId = (order.driverId ?? '').trim();
    final previousDriverName = (order.driverName ?? '').trim();

    if (mode == DeliveryReassignmentMode.returnToPool && !order.hasAssignedDriver) {
      throw ArgumentError(
        'Impossible de remettre en libre-service une commande sans livreur assigné.',
      );
    }

    final cleanNewId = (newDriverId ?? '').trim();
    final cleanNewName = (newDriverName ?? '').trim();
    final cleanNewPhone = (newDriverPhone ?? '').trim();

    if (mode == DeliveryReassignmentMode.directDriver) {
      if (cleanNewId.isEmpty) {
        throw ArgumentError('Veuillez sélectionner un livreur cible.');
      }
      if (previousDriverId.isNotEmpty && cleanNewId == previousDriverId) {
        throw ArgumentError('Le livreur cible est déjà assigné à cette commande.');
      }
    }

    final DateTime ts = now ?? DateTime.now();
    final historyEntry = <String, dynamic>{
      'reassignedAt': Timestamp.fromDate(ts),
      'reassignedBy': cleanAdminUid,
      if (adminEmail != null && adminEmail.trim().isNotEmpty)
        'reassignedByEmail': adminEmail.trim(),
      'previousDriverId': previousDriverId.isNotEmpty ? previousDriverId : null,
      'previousDriverName':
          previousDriverName.isNotEmpty ? previousDriverName : null,
      'newDriverId':
          mode == DeliveryReassignmentMode.directDriver ? cleanNewId : null,
      'newDriverName': mode == DeliveryReassignmentMode.directDriver &&
              cleanNewName.isNotEmpty
          ? cleanNewName
          : null,
      'mode': mode == DeliveryReassignmentMode.directDriver ? 'direct' : 'pool',
      'afterPickup': isAfterPickup,
      if (order.pickedUpAt != null)
        'previousPickedUpAt': Timestamp.fromDate(order.pickedUpAt!),
      if (cleanReason.isNotEmpty) 'reason': cleanReason,
    };

    final updatedHistory = <Map<String, dynamic>>[
      ...order.reassignmentHistory.map((e) => Map<String, dynamic>.from(e)),
      historyEntry,
    ];
    if (updatedHistory.length > maxHistoryEntries) {
      updatedHistory.removeRange(0, updatedHistory.length - maxHistoryEntries);
    }

    final payload = <String, dynamic>{
      if (mode == DeliveryReassignmentMode.returnToPool) ...{
        'driverId': null,
        'livreurId': null,
        'driverName': null,
        'driverPhone': null,
      } else ...{
        'driverId': cleanNewId,
        'livreurId': cleanNewId,
        'driverName': cleanNewName.isNotEmpty ? cleanNewName : 'Livreur Partenaire',
        'driverPhone': cleanNewPhone.isNotEmpty ? cleanNewPhone : null,
      },
      'pickedUpAt': null,
      'reassignmentCount': order.reassignmentCount + 1,
      'lastReassignedAt': Timestamp.fromDate(ts),
      'lastReassignedBy': cleanAdminUid,
      'lastReassignmentReason': cleanReason.isNotEmpty ? cleanReason : null,
      'lastReassignmentAfterPickup': isAfterPickup,
      'reassignmentHistory': updatedHistory,
    };

    return payload;
  }
}
