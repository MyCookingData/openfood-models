class LegalSectionItem {
  final String id;
  final String title;
  final String content;
  final bool isWarning;

  const LegalSectionItem({
    required this.id,
    required this.title,
    required this.content,
    this.isWarning = false,
  });

  LegalSectionItem copyWith({
    String? id,
    String? title,
    String? content,
    bool? isWarning,
  }) {
    return LegalSectionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      isWarning: isWarning ?? this.isWarning,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'isWarning': isWarning,
      };

  factory LegalSectionItem.fromJson(
    Map<String, dynamic> json, {
    String fallbackId = '',
  }) {
    final parsedId = (json['id'] ?? '').toString().trim();
    return LegalSectionItem(
      id: parsedId.isNotEmpty ? parsedId : fallbackId,
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      isWarning: json['isWarning'] == true,
    );
  }
}

class LegalSubscriptionPlanItem {
  final String id;
  final String title;
  final String price;
  final String periodLabel;
  final String accentColorHex;
  final bool isPopular;
  final List<String> features;

  const LegalSubscriptionPlanItem({
    required this.id,
    required this.title,
    required this.price,
    this.periodLabel = '/mois',
    this.accentColorHex = '#F59E0B',
    this.isPopular = false,
    this.features = const [],
  });

  LegalSubscriptionPlanItem copyWith({
    String? id,
    String? title,
    String? price,
    String? periodLabel,
    String? accentColorHex,
    bool? isPopular,
    List<String>? features,
  }) {
    return LegalSubscriptionPlanItem(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      periodLabel: periodLabel ?? this.periodLabel,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      isPopular: isPopular ?? this.isPopular,
      features: features ?? this.features,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'periodLabel': periodLabel,
        'accentColorHex': accentColorHex,
        'isPopular': isPopular,
        'features': features,
      };

  factory LegalSubscriptionPlanItem.fromJson(
    Map<String, dynamic> json, {
    String fallbackId = '',
  }) {
    final parsedId = (json['id'] ?? '').toString().trim();
    final rawFeatures = json['features'];
    final List<String> parsedFeatures = rawFeatures is List
        ? rawFeatures
            .map((e) => e.toString())
            .where((line) => line.trim().isNotEmpty)
            .toList()
        : const [];
    final rawPeriod = (json['periodLabel'] ?? '').toString().trim();
    final rawColor = (json['accentColorHex'] ?? '').toString().trim();
    return LegalSubscriptionPlanItem(
      id: parsedId.isNotEmpty ? parsedId : fallbackId,
      title: (json['title'] ?? '').toString(),
      price: (json['price'] ?? '').toString(),
      periodLabel: rawPeriod.isNotEmpty ? rawPeriod : '/mois',
      accentColorHex: rawColor.isNotEmpty ? rawColor : '#F59E0B',
      isPopular: json['isPopular'] == true,
      features: parsedFeatures,
    );
  }
}

/// Configuration globale des documents légaux de l'application mobile
/// (CGU / CGV, Remboursements, Abonnements Win, Mentions & RGPD),
/// stockée dans Firestore sous `settings/app_legal_documents`.
class LegalDocumentsConfig {
  static const String firestoreDocId = 'app_legal_documents';

  final String version;
  final DateTime? updatedAt;
  final String updatedBy;

  final String cguHeaderTitle;
  final List<LegalSectionItem> cguSections;

  final String refundHeaderTitle;
  final List<LegalSectionItem> refundSections;

  final String subscriptionsHeaderTitle;
  final List<LegalSubscriptionPlanItem> subscriptionPlans;
  final String subscriptionsNote;

  final String mentionsHeaderTitle;
  final List<LegalSectionItem> mentionsSections;

  const LegalDocumentsConfig({
    this.version = '1.0',
    this.updatedAt,
    this.updatedBy = '',
    required this.cguHeaderTitle,
    required this.cguSections,
    required this.refundHeaderTitle,
    required this.refundSections,
    required this.subscriptionsHeaderTitle,
    required this.subscriptionPlans,
    this.subscriptionsNote = '',
    required this.mentionsHeaderTitle,
    required this.mentionsSections,
  });

  static LegalDocumentsConfig get defaults => const LegalDocumentsConfig(
        version: '1.0',
        cguHeaderTitle: "Conditions Générales d'Utilisation et de Vente",
        cguSections: [
          LegalSectionItem(
            id: 'cgu_1',
            title: "1. Préambule & Société Éditrice",
            content:
                "Les présentes CGU régissent l'utilisation de l'Application et du Site OpenFood, édités et exploités par la société N2D NEW DELIVERY DRIVER, SAS au capital enregistrée au RCS de Fort-de-France sous le n° 992 130 476, dont le siège social est situé au 24, rue de l'enclos, 97222 Case-Pilote, Martinique.\n\nL'utilisation de la plateforme emporte acceptation pleine et entière des présentes conditions.",
          ),
          LegalSectionItem(
            id: 'cgu_2',
            title: "2. Services Fournis",
            content:
                "• Service d'intermédiation : mise en relation avec les Restaurants partenaires et Livreurs indépendants.\n• Service de commande & Click and Collect.\n• Service de paiement sécurisé pour le compte des restaurants tiers.\n• Frais de service : 5% du montant de la commande.\n• Taux de TVA : 2,1% (nourriture/boissons sans alcool) et 8,5% (alcool).",
          ),
          LegalSectionItem(
            id: 'cgu_3',
            title: "3. Commandes & Vente d'Alcool",
            content:
                "• L'achat d'alcool est formellement interdit aux mineurs de moins de 18 ans (art. L. 3342-1 du Code de la santé publique).\n• Le livreur est en droit d'exiger un justificatif d'identité avec photo.\n• En cas de refus ou de minorité, aucun produit alcoolisé ne sera remis et aucun remboursement ne sera dû.",
            isWarning: true,
          ),
          LegalSectionItem(
            id: 'cgu_4',
            title: "4. Livraison & Réception",
            content:
                "• L'adresse de livraison saisie doit être exacte et complète.\n• Si le Client ne se présente pas lors de l'arrivée notifiée du livreur ou avant la fermeture du restaurant (Click & Collect), la commande reste intégralement due et non remboursée.",
          ),
        ],
        refundHeaderTitle: "Politique de Remboursement & Réclamations",
        refundSections: [
          LegalSectionItem(
            id: 'refund_1',
            title: "Indisponibilité d'un Produit",
            content:
                "Si un article commandé est en rupture en cuisine, le Restaurant vous contactera pour proposer une alternative équivalente. En cas de refus, N2D NEW DELIVERY DRIVER procédera au remboursement du produit manquant dans les meilleurs délais (ou sous forme d'avoir avec votre accord).",
          ),
          LegalSectionItem(
            id: 'refund_2',
            title: "Produit Non-Conforme & Délai de 24h",
            content:
                "Toute réclamation relative à une non-conformité (produit endommagé, plat erroné) doit impérativement être transmise dans un délai maximal de 24 heures après la livraison.\n\n⚠️ OBLIGATION : La réclamation doit obligatoirement être accompagnée d'une photographie nette du produit et de la commande (via WhatsApp ou openfoodfwi@gmail.com). Sans photo, aucune réclamation ne pourra être instruite.",
            isWarning: true,
          ),
          LegalSectionItem(
            id: 'refund_3',
            title: "Exclusions Fermes de Remboursement",
            content:
                "Aucun remboursement ne sera accordé dans les situations suivantes :\n1. Absence du client au point de livraison à l'arrivée notifiée du livreur.\n2. Non-retrait d'une commande Click & Collect avant la fermeture du restaurant.\n3. Présentation d'un mineur pour la récupération d'une commande d'alcool.",
          ),
          LegalSectionItem(
            id: 'refund_4',
            title: "Annulation & Droit de Rétractation",
            content:
                "Une fois la commande acceptée par le restaurant, aucune annulation n'est possible. Conformément à l'art. L.221-18 du Code de la consommation, le droit de rétractation de 14 jours est exclu pour les denrées périssables et repas préparés.",
          ),
        ],
        subscriptionsHeaderTitle: "Offres & Formules Abonnés",
        subscriptionPlans: [
          LegalSubscriptionPlanItem(
            id: 'plan_win',
            title: 'OpenFood WIN',
            price: '2,99 €',
            periodLabel: '/mois',
            accentColorHex: '#F59E0B',
            features: [
              "Participation offerte aux jeux concours",
              "Accès aux réductions & offres privées flash",
              "1 code promo spécial anniversaire (-10%)",
              "1 € de cashback offert dès l'abonnement",
            ],
          ),
          LegalSubscriptionPlanItem(
            id: 'plan_smart',
            title: 'OpenFood SMART',
            price: '5,99 €',
            periodLabel: '/mois',
            accentColorHex: '#22C55E',
            isPopular: true,
            features: [
              "Tous les avantages OpenFood WIN",
              "1% de cashback offert sur chaque commande",
              "5% de réduction directe sur vos commandes",
            ],
          ),
          LegalSubscriptionPlanItem(
            id: 'plan_max',
            title: 'OpenFood MAX',
            price: '9,99 €',
            periodLabel: '/mois',
            accentColorHex: '#F59E0B',
            features: [
              "Tous les avantages OpenFood WIN",
              "3% de cashback offert sur chaque commande",
              "10% de réduction directe sur les plats",
              "1 livraison gratuite par mois (rayon ≤ 5 km)",
            ],
          ),
        ],
        subscriptionsNote: '',
        mentionsHeaderTitle: "Mentions Légales & Protection des Données",
        mentionsSections: [
          LegalSectionItem(
            id: 'mentions_1',
            title: "Identité de la Société",
            content:
                "• Dénomination : N2D NEW DELIVERY DRIVER SAS\n• RCS : Fort-de-France 992 130 476\n• Siège social : 24, rue de l'enclos, 97222 Case-Pilote, Martinique\n• Contact SAV / DPO : openfoodfwi@gmail.com & WhatsApp\n• Site web : https://www.openfood.fr",
          ),
          LegalSectionItem(
            id: 'mentions_2',
            title: "Protection des Données (RGPD)",
            content:
                "Vos données personnelles (nom, email, téléphone, coordonnées GPS de livraison) sont collectées uniquement pour la finalité de préparation, livraison et facturation de vos commandes.\n\nVous disposez d'un droit d'accès, de rectification et d'effacement auprès de notre délégué à la protection des données par email à openfoodfwi@gmail.com.",
          ),
        ],
      );

  LegalDocumentsConfig copyWith({
    String? version,
    DateTime? updatedAt,
    bool clearUpdatedAt = false,
    String? updatedBy,
    String? cguHeaderTitle,
    List<LegalSectionItem>? cguSections,
    String? refundHeaderTitle,
    List<LegalSectionItem>? refundSections,
    String? subscriptionsHeaderTitle,
    List<LegalSubscriptionPlanItem>? subscriptionPlans,
    String? subscriptionsNote,
    String? mentionsHeaderTitle,
    List<LegalSectionItem>? mentionsSections,
  }) {
    return LegalDocumentsConfig(
      version: version ?? this.version,
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
      updatedBy: updatedBy ?? this.updatedBy,
      cguHeaderTitle: cguHeaderTitle ?? this.cguHeaderTitle,
      cguSections: cguSections ?? this.cguSections,
      refundHeaderTitle: refundHeaderTitle ?? this.refundHeaderTitle,
      refundSections: refundSections ?? this.refundSections,
      subscriptionsHeaderTitle:
          subscriptionsHeaderTitle ?? this.subscriptionsHeaderTitle,
      subscriptionPlans: subscriptionPlans ?? this.subscriptionPlans,
      subscriptionsNote: subscriptionsNote ?? this.subscriptionsNote,
      mentionsHeaderTitle: mentionsHeaderTitle ?? this.mentionsHeaderTitle,
      mentionsSections: mentionsSections ?? this.mentionsSections,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version.trim().isNotEmpty ? version.trim() : '1.0',
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
        'updatedBy': updatedBy,
        'cguHeaderTitle': cguHeaderTitle,
        'cguSections': cguSections.map((s) => s.toJson()).toList(),
        'refundHeaderTitle': refundHeaderTitle,
        'refundSections': refundSections.map((s) => s.toJson()).toList(),
        'subscriptionsHeaderTitle': subscriptionsHeaderTitle,
        'subscriptionPlans': subscriptionPlans.map((p) => p.toJson()).toList(),
        'subscriptionsNote': subscriptionsNote,
        'mentionsHeaderTitle': mentionsHeaderTitle,
        'mentionsSections': mentionsSections.map((s) => s.toJson()).toList(),
      };

  static DateTime? _parseUpdatedAt(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    try {
      final result = (raw as dynamic).toDate();
      if (result is DateTime) return result;
    } catch (_) {}
    return null;
  }

  static List<LegalSectionItem> _parseSections(
    dynamic raw,
    List<LegalSectionItem> fallback,
    String prefix,
  ) {
    if (raw is! List) return fallback;
    final List<LegalSectionItem> parsed = [];
    for (int i = 0; i < raw.length; i++) {
      final entry = raw[i];
      if (entry is Map) {
        parsed.add(
          LegalSectionItem.fromJson(
            Map<String, dynamic>.from(entry),
            fallbackId: '${prefix}_${i + 1}',
          ),
        );
      }
    }
    return parsed;
  }

  static List<LegalSubscriptionPlanItem> _parsePlans(
    dynamic raw,
    List<LegalSubscriptionPlanItem> fallback,
  ) {
    if (raw is! List) return fallback;
    final List<LegalSubscriptionPlanItem> parsed = [];
    for (int i = 0; i < raw.length; i++) {
      final entry = raw[i];
      if (entry is Map) {
        parsed.add(
          LegalSubscriptionPlanItem.fromJson(
            Map<String, dynamic>.from(entry),
            fallbackId: 'plan_${i + 1}',
          ),
        );
      }
    }
    return parsed;
  }

  factory LegalDocumentsConfig.fromJson(Map<String, dynamic>? json) {
    final fallback = defaults;
    if (json == null || json.isEmpty) return fallback;

    final rawVersion = (json['version'] ?? '').toString().trim();
    final rawCguHeader = (json['cguHeaderTitle'] ?? '').toString();
    final rawRefundHeader = (json['refundHeaderTitle'] ?? '').toString();
    final rawSubHeader = (json['subscriptionsHeaderTitle'] ?? '').toString();
    final rawMentionsHeader = (json['mentionsHeaderTitle'] ?? '').toString();

    return LegalDocumentsConfig(
      version: rawVersion.isNotEmpty ? rawVersion : fallback.version,
      updatedAt: _parseUpdatedAt(json['updatedAt']),
      updatedBy: (json['updatedBy'] ?? '').toString(),
      cguHeaderTitle: json.containsKey('cguHeaderTitle')
          ? rawCguHeader
          : fallback.cguHeaderTitle,
      cguSections: _parseSections(
        json['cguSections'],
        fallback.cguSections,
        'cgu',
      ),
      refundHeaderTitle: json.containsKey('refundHeaderTitle')
          ? rawRefundHeader
          : fallback.refundHeaderTitle,
      refundSections: _parseSections(
        json['refundSections'],
        fallback.refundSections,
        'refund',
      ),
      subscriptionsHeaderTitle: json.containsKey('subscriptionsHeaderTitle')
          ? rawSubHeader
          : fallback.subscriptionsHeaderTitle,
      subscriptionPlans: _parsePlans(
        json['subscriptionPlans'],
        fallback.subscriptionPlans,
      ),
      subscriptionsNote: (json['subscriptionsNote'] ?? '').toString(),
      mentionsHeaderTitle: json.containsKey('mentionsHeaderTitle')
          ? rawMentionsHeader
          : fallback.mentionsHeaderTitle,
      mentionsSections: _parseSections(
        json['mentionsSections'],
        fallback.mentionsSections,
        'mentions',
      ),
    );
  }
}
