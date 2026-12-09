class CategoryModel {
  final String id;
  final String name;
  final double defaultVatRate;
  final int order;
  final List<String> parentCategoryIds;
  final String? icon;

  CategoryModel({
    required this.id,
    required this.name,
    this.defaultVatRate = 2.1,
    this.order = 0,
    this.parentCategoryIds = const [],
    this.icon,
  });

  CategoryModel copyWith({
    String? id,
    String? name,
    double? defaultVatRate,
    int? order,
    List<String>? parentCategoryIds,
    String? icon,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      defaultVatRate: defaultVatRate ?? this.defaultVatRate,
      order: order ?? this.order,
      parentCategoryIds: parentCategoryIds ?? this.parentCategoryIds,
      icon: icon ?? this.icon,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'defaultVatRate': defaultVatRate,
        'order': order,
        'parentCategoryIds': parentCategoryIds,
        if (icon != null && icon!.trim().isNotEmpty) 'icon': icon,
      };

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final List<String> parsedParents = [];
    void addParent(dynamic raw) {
      final s = (raw ?? '').toString().trim();
      if (s.isNotEmpty && !parsedParents.contains(s)) {
        parsedParents.add(s);
      }
    }

    final rawList = json['parentCategoryIds'];
    if (rawList is List) {
      for (final item in rawList) {
        addParent(item);
      }
    }
    if (json['parentCategoryId'] != null) {
      addParent(json['parentCategoryId']);
    }

    final rawIcon = json['icon']?.toString().trim();

    return CategoryModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      defaultVatRate: (json['defaultVatRate'] as num?)?.toDouble() ?? 2.1,
      order: (json['order'] as num?)?.toInt() ?? 0,
      parentCategoryIds: List<String>.unmodifiable(parsedParents),
      icon: (rawIcon != null && rawIcon.isNotEmpty) ? rawIcon : null,
    );
  }
}
