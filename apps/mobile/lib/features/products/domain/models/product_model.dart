class ProductModel {
  final String id;
  final String name;
  final String? description;
  final double unitPrice;
  final String currency;
  final String? unit;
  final int? stock;
  final bool isActive;
  final DateTime createdAt;

  const ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.unitPrice,
    required this.currency,
    this.unit,
    this.stock,
    required this.isActive,
    required this.createdAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'XOF',
      unit: json['unit'] as String?,
      stock: (json['stock'] as num?)?.toInt(),
      isActive: json['isActive'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (description != null) 'description': description,
        'unitPrice': unitPrice,
        'currency': currency,
        if (unit != null) 'unit': unit,
        if (stock != null) 'stock': stock,
        'isActive': isActive,
      };

  ProductModel copyWith({
    String? id,
    String? name,
    String? description,
    double? unitPrice,
    String? currency,
    String? unit,
    int? stock,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      unitPrice: unitPrice ?? this.unitPrice,
      currency: currency ?? this.currency,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
