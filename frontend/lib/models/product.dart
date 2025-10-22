import 'dart:io';

class Product {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final File? localImage; // صورة محلية
  final double originalPrice;
  final double? discountedPrice;
  final ProductType type;
  final DateTime createdAt;
  final DateTime updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    this.localImage,
    required this.originalPrice,
    this.discountedPrice,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['image_url'] ?? '',
      localImage: null, // لا يتم تحميل الصور المحلية من JSON
      originalPrice: _parseDouble(json['original_price']) ?? 0.0,
      discountedPrice: json['discounted_price'] != null
          ? _parseDouble(json['discounted_price'])
          : null,
      type: ProductType.fromString(json['type'] ?? 'product'),
      createdAt: DateTime.parse(
        json['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updated_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image_url': imageUrl,
      'original_price': originalPrice,
      'discounted_price': discountedPrice,
      'type': type.toString(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    File? localImage,
    double? originalPrice,
    double? discountedPrice,
    ProductType? type,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      localImage: localImage ?? this.localImage,
      originalPrice: originalPrice ?? this.originalPrice,
      discountedPrice: discountedPrice ?? this.discountedPrice,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // حساب نسبة الخصم
  double get discountPercentage {
    if (discountedPrice == null) return 0;
    return ((originalPrice - discountedPrice!) / originalPrice) * 100;
  }

  // التحقق من وجود خصم
  bool get hasDiscount =>
      discountedPrice != null && discountedPrice! < originalPrice;

  // دالة مساعدة لتحويل القيم إلى double بأمان
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }
}

enum ProductType {
  post('بوست'),
  product('منتج'),
  service('خدمة'),
  offer('عرض');

  const ProductType(this.displayName);
  final String displayName;

  static ProductType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'post':
      case 'بوست':
        return ProductType.post;
      case 'product':
      case 'منتج':
        return ProductType.product;
      case 'service':
      case 'خدمة':
        return ProductType.service;
      case 'offer':
      case 'عرض':
        return ProductType.offer;
      default:
        return ProductType.post;
    }
  }

  @override
  String toString() {
    switch (this) {
      case ProductType.post:
        return 'post';
      case ProductType.product:
        return 'product';
      case ProductType.service:
        return 'service';
      case ProductType.offer:
        return 'offer';
    }
  }
}
