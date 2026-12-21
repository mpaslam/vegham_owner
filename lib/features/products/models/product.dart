import 'package:equatable/equatable.dart';

/// Represents a product belonging to an owner's shop.
class Product extends Equatable {
  const Product({
    required this.id,
    required this.shopId,
    required this.name,
    this.image,
    required this.category,
    required this.sellingPrice,
    required this.offerPrice,
    required this.unit,
    required this.quantity,
    required this.description,
    required this.isAvailable,
    this.createdAt,
  });

  final String id;
  final String shopId;
  final String name;
  final String? image;
  final String category;
  final double sellingPrice;
  final double? offerPrice;
  final String unit;
  final int quantity;
  final String description;
  final bool isAvailable;
  final DateTime? createdAt;

  bool get hasOffer => offerPrice != null && offerPrice! < sellingPrice;

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawSellingPrice = json['sellingPrice'];
    final rawOfferPrice = json['offerPrice'];
    final rawQuantity = json['quantity'];
    final rawImage = json['image']?.toString().trim();

    return Product(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      shopId: (json['shop'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      image: (rawImage == null || rawImage.isEmpty) ? null : rawImage,
      category: (json['category'] ?? '').toString(),
      sellingPrice: rawSellingPrice is num
          ? rawSellingPrice.toDouble()
          : double.tryParse(rawSellingPrice?.toString() ?? '') ?? 0.0,
      offerPrice: rawOfferPrice == null
          ? null
          : (rawOfferPrice is num
                ? rawOfferPrice.toDouble()
                : double.tryParse(rawOfferPrice.toString())),
      unit: (json['unit'] ?? '').toString(),
      quantity: rawQuantity is num
          ? rawQuantity.toInt()
          : int.tryParse(rawQuantity?.toString() ?? '') ?? 0,
      description: (json['description'] ?? '').toString(),
      isAvailable: json['isAvailable'] is bool
          ? json['isAvailable'] as bool
          : true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toPayloadJson() {
    return {
      'name': name.trim(),
      'image': image?.trim() ?? '',
      'category': category.trim(),
      'sellingPrice': sellingPrice,
      'offerPrice': offerPrice,
      'unit': unit.trim(),
      'quantity': quantity,
      'description': description.trim(),
      'isAvailable': isAvailable,
    };
  }

  Product copyWith({
    String? id,
    String? shopId,
    String? name,
    String? image,
    bool clearImage = false,
    String? category,
    double? sellingPrice,
    double? offerPrice,
    bool clearOfferPrice = false,
    String? unit,
    int? quantity,
    String? description,
    bool? isAvailable,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      name: name ?? this.name,
      image: clearImage ? null : (image ?? this.image),
      category: category ?? this.category,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      offerPrice: clearOfferPrice ? null : (offerPrice ?? this.offerPrice),
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      description: description ?? this.description,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopId,
    name,
    image,
    category,
    sellingPrice,
    offerPrice,
    unit,
    quantity,
    description,
    isAvailable,
    createdAt,
  ];
}
