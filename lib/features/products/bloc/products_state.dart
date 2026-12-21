part of 'products_bloc.dart';

/// Base class for product management states.
sealed class ProductsState extends Equatable {
  const ProductsState();

  @override
  List<Object?> get props => [];
}

/// Initial state before products are loaded.
final class ProductsInitial extends ProductsState {
  const ProductsInitial();
}

/// Loading state for initial product catalog fetch.
final class ProductsLoading extends ProductsState {
  const ProductsLoading();
}

/// Loaded state holding the owner's shop, products list, and image draft state.
final class ProductsLoaded extends ProductsState {
  const ProductsLoaded({
    required this.products,
    required this.shop,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.isUploadingImage = false,
    this.busyProductId,
    this.selectedImagePath,
    this.uploadedImageUrl,
    this.imageError,
  });

  final List<Product> products;
  final OwnerShop? shop;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool isUploadingImage;
  final String? busyProductId;
  final String? selectedImagePath;
  final String? uploadedImageUrl;
  final String? imageError;

  bool get canManageProducts => shop?.canManageProducts ?? false;

  ProductsLoaded copyWith({
    List<Product>? products,
    OwnerShop? shop,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? isUploadingImage,
    String? busyProductId,
    bool clearBusyProductId = false,
    String? selectedImagePath,
    bool clearSelectedImagePath = false,
    String? uploadedImageUrl,
    bool clearUploadedImageUrl = false,
    String? imageError,
    bool clearImageError = false,
  }) {
    return ProductsLoaded(
      products: products ?? this.products,
      shop: shop ?? this.shop,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isUploadingImage: isUploadingImage ?? this.isUploadingImage,
      busyProductId: clearBusyProductId
          ? null
          : (busyProductId ?? this.busyProductId),
      selectedImagePath: clearSelectedImagePath
          ? null
          : (selectedImagePath ?? this.selectedImagePath),
      uploadedImageUrl: clearUploadedImageUrl
          ? null
          : (uploadedImageUrl ?? this.uploadedImageUrl),
      imageError: clearImageError ? null : (imageError ?? this.imageError),
    );
  }

  @override
  List<Object?> get props => [
    products,
    shop,
    isRefreshing,
    isSubmitting,
    isUploadingImage,
    busyProductId,
    selectedImagePath,
    uploadedImageUrl,
    imageError,
  ];
}

/// Emitted after a create, update, availability change, or delete succeeds.
final class ProductsActionSuccess extends ProductsState {
  const ProductsActionSuccess({
    required this.products,
    required this.shop,
    required this.message,
  });

  final List<Product> products;
  final OwnerShop? shop;
  final String message;

  bool get canManageProducts => shop?.canManageProducts ?? false;

  @override
  List<Object?> get props => [products, shop, message];
}

/// Emitted when loading or mutating products fails.
final class ProductsFailure extends ProductsState {
  const ProductsFailure({
    required this.message,
    this.products,
    this.shop,
    this.selectedImagePath,
    this.uploadedImageUrl,
  });

  final String message;
  final List<Product>? products;
  final OwnerShop? shop;
  final String? selectedImagePath;
  final String? uploadedImageUrl;

  bool get canManageProducts => shop?.canManageProducts ?? false;

  @override
  List<Object?> get props => [
    message,
    products,
    shop,
    selectedImagePath,
    uploadedImageUrl,
  ];
}
