import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../../dashboard/models/owner_shop.dart';
import '../models/product.dart';
import '../repository/product_repository.dart';

part 'products_event.dart';
part 'products_state.dart';

/// Manages owner product catalog state using flutter_bloc.
class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  static const int maxImageSizeBytes = 5 * 1024 * 1024;
  static const Set<String> allowedImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  ProductsBloc({required this._productRepository})
    : super(const ProductsInitial()) {
    on<ProductsLoadRequested>((event, emit) async {
      if (state is ProductsLoading) {
        return;
      }

      emit(const ProductsLoading());
      await _loadCatalog(emit);
    });

    on<ProductsRefreshRequested>((event, emit) async {
      final current = state;
      if (current is ProductsLoading) {
        return;
      }
      if (current is ProductsLoaded && current.isRefreshing) {
        return;
      }

      final existingProducts = _currentProducts();
      final existingShop = _currentShop();
      final selectedImagePath = _currentSelectedImagePath();
      final uploadedImageUrl = _currentUploadedImageUrl();

      if (existingProducts != null) {
        emit(
          ProductsLoaded(
            products: existingProducts,
            shop: existingShop,
            isRefreshing: true,
            selectedImagePath: selectedImagePath,
            uploadedImageUrl: uploadedImageUrl,
          ),
        );
      } else {
        emit(const ProductsLoading());
      }

      await _loadCatalog(
        emit,
        fallbackProducts: existingProducts,
        fallbackShop: existingShop,
        selectedImagePath: selectedImagePath,
        uploadedImageUrl: uploadedImageUrl,
      );
    });

    on<ProductImageSelected>((event, emit) {
      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();
      final validationError = _validateImageFile(event.filePath);

      if (validationError != null) {
        emit(
          ProductsLoaded(
            products: existingProducts,
            shop: existingShop,
            imageError: validationError,
          ),
        );
        return;
      }

      emit(
        ProductsLoaded(
          products: existingProducts,
          shop: existingShop,
          selectedImagePath: event.filePath,
        ),
      );
    });

    on<ProductImageRemoved>((event, emit) {
      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();

      emit(ProductsLoaded(products: existingProducts, shop: existingShop));
    });

    on<ProductImageUploadRequested>((event, emit) async {
      if (_isBusy()) {
        return;
      }

      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();
      final validationError = _validateImageFile(event.filePath);

      if (validationError != null) {
        emit(
          ProductsLoaded(
            products: existingProducts,
            shop: existingShop,
            imageError: validationError,
          ),
        );
        return;
      }

      emit(
        ProductsLoaded(
          products: existingProducts,
          shop: existingShop,
          isUploadingImage: true,
          selectedImagePath: event.filePath,
        ),
      );

      try {
        final imageUrl = await _productRepository.uploadProductImage(
          event.filePath,
        );
        emit(
          ProductsLoaded(
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: event.filePath,
            uploadedImageUrl: imageUrl,
          ),
        );
      } on ApiException catch (e) {
        emit(
          ProductsFailure(
            message: e.message,
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: event.filePath,
          ),
        );
      } catch (_) {
        emit(
          ProductsFailure(
            message: 'Unable to upload product image. Please try again.',
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: event.filePath,
          ),
        );
      }
    });

    on<ProductCreateRequested>((event, emit) async {
      if (_isBusy()) {
        return;
      }

      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();
      final localPath = event.localImagePath?.trim();
      String? resolvedImage = event.image?.trim();

      if (localPath != null && localPath.isNotEmpty) {
        final validationError = _validateImageFile(localPath);
        if (validationError != null) {
          emit(
            ProductsFailure(
              message: validationError,
              products: existingProducts,
              shop: existingShop,
            ),
          );
          return;
        }

        emit(
          ProductsLoaded(
            products: existingProducts,
            shop: existingShop,
            isSubmitting: true,
            isUploadingImage: true,
            selectedImagePath: localPath,
          ),
        );

        try {
          resolvedImage = await _productRepository.uploadProductImage(
            localPath,
          );
        } on ApiException catch (e) {
          emit(
            ProductsFailure(
              message: e.message,
              products: existingProducts,
              shop: existingShop,
              selectedImagePath: localPath,
            ),
          );
          return;
        } catch (_) {
          emit(
            ProductsFailure(
              message: 'Unable to upload product image. Please try again.',
              products: existingProducts,
              shop: existingShop,
              selectedImagePath: localPath,
            ),
          );
          return;
        }
      }

      emit(
        ProductsLoaded(
          products: existingProducts,
          shop: existingShop,
          isSubmitting: true,
          selectedImagePath: localPath,
          uploadedImageUrl: resolvedImage,
        ),
      );

      try {
        final result = await _productRepository.createProduct(
          name: event.name,
          image: resolvedImage,
          category: event.category,
          sellingPrice: event.sellingPrice,
          offerPrice: event.offerPrice,
          unit: event.unit,
          quantity: event.quantity,
          description: event.description,
          isAvailable: event.isAvailable,
        );

        final refreshedProducts = await _fetchProductsWithFallback([
          result.product,
          ...existingProducts,
        ]);

        emit(
          ProductsActionSuccess(
            products: refreshedProducts,
            shop: existingShop,
            message: result.message,
          ),
        );
      } on ApiException catch (e) {
        emit(
          ProductsFailure(
            message: e.message,
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: localPath,
            uploadedImageUrl: resolvedImage,
          ),
        );
      } catch (_) {
        emit(
          ProductsFailure(
            message: 'Unable to create product. Please try again.',
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: localPath,
            uploadedImageUrl: resolvedImage,
          ),
        );
      }
    });

    on<ProductUpdateRequested>((event, emit) async {
      if (_isBusy()) {
        return;
      }

      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();
      final localPath = event.localImagePath?.trim();
      String? resolvedImage = event.image?.trim();

      if (localPath != null && localPath.isNotEmpty) {
        final validationError = _validateImageFile(localPath);
        if (validationError != null) {
          emit(
            ProductsFailure(
              message: validationError,
              products: existingProducts,
              shop: existingShop,
            ),
          );
          return;
        }

        emit(
          ProductsLoaded(
            products: existingProducts,
            shop: existingShop,
            isSubmitting: true,
            isUploadingImage: true,
            busyProductId: event.productId,
            selectedImagePath: localPath,
          ),
        );

        try {
          resolvedImage = await _productRepository.uploadProductImage(
            localPath,
          );
        } on ApiException catch (e) {
          emit(
            ProductsFailure(
              message: e.message,
              products: existingProducts,
              shop: existingShop,
              selectedImagePath: localPath,
            ),
          );
          return;
        } catch (_) {
          emit(
            ProductsFailure(
              message: 'Unable to upload product image. Please try again.',
              products: existingProducts,
              shop: existingShop,
              selectedImagePath: localPath,
            ),
          );
          return;
        }
      }

      emit(
        ProductsLoaded(
          products: existingProducts,
          shop: existingShop,
          isSubmitting: true,
          busyProductId: event.productId,
          selectedImagePath: localPath,
          uploadedImageUrl: resolvedImage,
        ),
      );

      try {
        final result = await _productRepository.updateProduct(
          productId: event.productId,
          name: event.name,
          image: resolvedImage,
          category: event.category,
          sellingPrice: event.sellingPrice,
          offerPrice: event.offerPrice,
          unit: event.unit,
          quantity: event.quantity,
          description: event.description,
          isAvailable: event.isAvailable,
        );

        final fallbackUpdated = existingProducts
            .map((p) => p.id == event.productId ? result.product : p)
            .toList();
        final refreshedProducts = await _fetchProductsWithFallback(
          fallbackUpdated,
        );

        emit(
          ProductsActionSuccess(
            products: refreshedProducts,
            shop: existingShop,
            message: result.message,
          ),
        );
      } on ApiException catch (e) {
        emit(
          ProductsFailure(
            message: e.message,
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: localPath,
            uploadedImageUrl: resolvedImage,
          ),
        );
      } catch (_) {
        emit(
          ProductsFailure(
            message: 'Unable to update product. Please try again.',
            products: existingProducts,
            shop: existingShop,
            selectedImagePath: localPath,
            uploadedImageUrl: resolvedImage,
          ),
        );
      }
    });

    on<ProductDeleteRequested>((event, emit) async {
      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();

      emit(
        ProductsLoaded(
          products: existingProducts,
          shop: existingShop,
          busyProductId: event.productId,
        ),
      );

      try {
        final message = await _productRepository.deleteProduct(event.productId);
        final updated = existingProducts
            .where((p) => p.id != event.productId)
            .toList();

        emit(
          ProductsActionSuccess(
            products: updated,
            shop: existingShop,
            message: message,
          ),
        );
      } on ApiException catch (e) {
        emit(
          ProductsFailure(
            message: e.message,
            products: existingProducts,
            shop: existingShop,
          ),
        );
      } catch (_) {
        emit(
          ProductsFailure(
            message: 'Unable to delete product. Please try again.',
            products: existingProducts,
            shop: existingShop,
          ),
        );
      }
    });

    on<ProductAvailabilityUpdateRequested>((event, emit) async {
      final existingProducts = _currentProducts() ?? const <Product>[];
      final existingShop = _currentShop();

      emit(
        ProductsLoaded(
          products: existingProducts,
          shop: existingShop,
          busyProductId: event.productId,
        ),
      );

      try {
        final result = await _productRepository.updateAvailability(
          productId: event.productId,
          isAvailable: event.isAvailable,
        );

        final updated = existingProducts
            .map((p) => p.id == event.productId ? result.product : p)
            .toList();

        emit(
          ProductsActionSuccess(
            products: updated,
            shop: existingShop,
            message: result.message,
          ),
        );
      } on ApiException catch (e) {
        emit(
          ProductsFailure(
            message: e.message,
            products: existingProducts,
            shop: existingShop,
          ),
        );
      } catch (_) {
        emit(
          ProductsFailure(
            message: 'Unable to update availability. Please try again.',
            products: existingProducts,
            shop: existingShop,
          ),
        );
      }
    });
  }

  final ProductRepository _productRepository;

  bool _isBusy() {
    final current = state;
    return current is ProductsLoaded &&
        (current.isSubmitting || current.isUploadingImage);
  }

  String? _validateImageFile(String filePath) {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty) {
      return 'Selected image file could not be found.';
    }

    final dotIndex = trimmed.lastIndexOf('.');
    final extension = dotIndex >= 0 && dotIndex < trimmed.length - 1
        ? trimmed.substring(dotIndex + 1).toLowerCase()
        : '';

    if (!allowedImageExtensions.contains(extension)) {
      return 'Unsupported image format. Please choose a JPEG, JPG, PNG, or WEBP image.';
    }

    final file = File(trimmed);
    if (!file.existsSync()) {
      return 'Selected image file could not be found.';
    }

    final length = file.lengthSync();
    if (length > maxImageSizeBytes) {
      return 'Image size must not exceed 5 MB.';
    }

    return null;
  }

  List<Product>? _currentProducts() {
    return switch (state) {
      ProductsLoaded(:final products) => products,
      ProductsActionSuccess(:final products) => products,
      ProductsFailure(:final products) => products,
      _ => null,
    };
  }

  OwnerShop? _currentShop() {
    return switch (state) {
      ProductsLoaded(:final shop) => shop,
      ProductsActionSuccess(:final shop) => shop,
      ProductsFailure(:final shop) => shop,
      _ => null,
    };
  }

  String? _currentSelectedImagePath() {
    return switch (state) {
      ProductsLoaded(:final selectedImagePath) => selectedImagePath,
      ProductsFailure(:final selectedImagePath) => selectedImagePath,
      _ => null,
    };
  }

  String? _currentUploadedImageUrl() {
    return switch (state) {
      ProductsLoaded(:final uploadedImageUrl) => uploadedImageUrl,
      ProductsFailure(:final uploadedImageUrl) => uploadedImageUrl,
      _ => null,
    };
  }

  Future<List<Product>> _fetchProductsWithFallback(
    List<Product> fallback,
  ) async {
    try {
      return await _productRepository.fetchMyProducts();
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _loadCatalog(
    Emitter<ProductsState> emit, {
    List<Product>? fallbackProducts,
    OwnerShop? fallbackShop,
    String? selectedImagePath,
    String? uploadedImageUrl,
  }) async {
    try {
      final shop = await _productRepository.fetchMyShop();
      if (shop == null) {
        emit(const ProductsLoaded(products: [], shop: null));
        return;
      }

      final products = await _productRepository.fetchMyProducts();
      emit(
        ProductsLoaded(
          products: products,
          shop: shop,
          selectedImagePath: selectedImagePath,
          uploadedImageUrl: uploadedImageUrl,
        ),
      );
    } on ApiException catch (e) {
      emit(
        ProductsFailure(
          message: e.message,
          products: fallbackProducts,
          shop: fallbackShop,
          selectedImagePath: selectedImagePath,
          uploadedImageUrl: uploadedImageUrl,
        ),
      );
    } catch (_) {
      emit(
        ProductsFailure(
          message: 'Unable to load products. Please try again.',
          products: fallbackProducts,
          shop: fallbackShop,
          selectedImagePath: selectedImagePath,
          uploadedImageUrl: uploadedImageUrl,
        ),
      );
    }
  }
}
