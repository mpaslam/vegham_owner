part of 'products_bloc.dart';

sealed class ProductsEvent extends Equatable {
  const ProductsEvent();

  @override
  List<Object?> get props => [];
}

final class ProductsLoadRequested extends ProductsEvent {
  const ProductsLoadRequested();
}

final class ProductsRefreshRequested extends ProductsEvent {
  const ProductsRefreshRequested();
}

final class ProductImageSelected extends ProductsEvent {
  const ProductImageSelected({required this.filePath});

  final String filePath;

  @override
  List<Object?> get props => [filePath];
}

final class ProductImageRemoved extends ProductsEvent {
  const ProductImageRemoved();
}

final class ProductImageUploadRequested extends ProductsEvent {
  const ProductImageUploadRequested({required this.filePath});

  final String filePath;

  @override
  List<Object?> get props => [filePath];
}

final class ProductCreateRequested extends ProductsEvent {
  const ProductCreateRequested({
    required this.name,
    this.image,
    this.localImagePath,
    required this.category,
    required this.sellingPrice,
    this.offerPrice,
    required this.unit,
    required this.quantity,
    required this.description,
    required this.isAvailable,
  });

  final String name;
  final String? image;
  final String? localImagePath;
  final String category;
  final double sellingPrice;
  final double? offerPrice;
  final String unit;
  final int quantity;
  final String description;
  final bool isAvailable;

  @override
  List<Object?> get props => [
    name,
    image,
    localImagePath,
    category,
    sellingPrice,
    offerPrice,
    unit,
    quantity,
    description,
    isAvailable,
  ];
}

final class ProductUpdateRequested extends ProductsEvent {
  const ProductUpdateRequested({
    required this.productId,
    required this.name,
    this.image,
    this.localImagePath,
    required this.category,
    required this.sellingPrice,
    this.offerPrice,
    required this.unit,
    required this.quantity,
    required this.description,
    required this.isAvailable,
  });

  final String productId;
  final String name;
  final String? image;
  final String? localImagePath;
  final String category;
  final double sellingPrice;
  final double? offerPrice;
  final String unit;
  final int quantity;
  final String description;
  final bool isAvailable;

  @override
  List<Object?> get props => [
    productId,
    name,
    image,
    localImagePath,
    category,
    sellingPrice,
    offerPrice,
    unit,
    quantity,
    description,
    isAvailable,
  ];
}

final class ProductDeleteRequested extends ProductsEvent {
  const ProductDeleteRequested({required this.productId});

  final String productId;

  @override
  List<Object?> get props => [productId];
}

final class ProductAvailabilityUpdateRequested extends ProductsEvent {
  const ProductAvailabilityUpdateRequested({
    required this.productId,
    required this.isAvailable,
  });

  final String productId;
  final bool isAvailable;

  @override
  List<Object?> get props => [productId, isAvailable];
}
