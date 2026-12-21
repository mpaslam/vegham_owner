import 'package:equatable/equatable.dart';

/// Represents a product returned by `/api/products/my-products`.
class DashboardProduct extends Equatable {
  const DashboardProduct({
    required this.id,
    required this.name,
    required this.image,
    required this.category,
    required this.sellingPrice,
    required this.offerPrice,
    required this.unit,
    required this.quantity,
    required this.description,
    required this.isAvailable,
  });

  final String id;
  final String name;
  final String image;
  final String category;
  final double sellingPrice;
  final double? offerPrice;
  final String unit;
  final int quantity;
  final String description;
  final bool isAvailable;

  bool get hasOffer => offerPrice != null && offerPrice! < sellingPrice;

  factory DashboardProduct.fromJson(Map<String, dynamic> json) {
    final rawSellingPrice = json['sellingPrice'];
    final rawOfferPrice = json['offerPrice'];
    final rawQuantity = json['quantity'];

    return DashboardProduct(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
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
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    image,
    category,
    sellingPrice,
    offerPrice,
    unit,
    quantity,
    description,
    isAvailable,
  ];
}
