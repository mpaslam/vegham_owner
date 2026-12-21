import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../dashboard/models/owner_shop.dart';
import '../models/product.dart';

/// Repository responsible for owner product CRUD operations.
class ProductRepository {
  ProductRepository({required this._apiClient});

  final ApiClient _apiClient;
  Future<OwnerShop?>? _inFlightShopRequest;

  /// Fetches the authenticated owner's shop from `GET /api/shops/my-shop`.
  ///
  /// Deduplicates concurrent in-flight requests and returns `null` on 404.
  Future<OwnerShop?> fetchMyShop() {
    final inFlight = _inFlightShopRequest;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchMyShopInternal().whenComplete(() {
      _inFlightShopRequest = null;
    });
    _inFlightShopRequest = future;
    return future;
  }

  Future<OwnerShop?> _fetchMyShopInternal() async {
    try {
      final response = await _apiClient.get(ApiConstants.myShop);
      if (response is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Unexpected response format while verifying shop status.',
        );
      }

      final shopRaw = response['shop'];
      if (shopRaw is! Map<String, dynamic>) {
        return null;
      }

      return OwnerShop.fromJson(shopRaw);
    } on ApiException catch (e) {
      if (e.isNotFound) {
        return null;
      }
      if (e.isUnauthorized) {
        throw ApiException(
          message: 'Your session has expired. Please sign in again.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      if (e.isForbidden) {
        throw ApiException(
          message: e.message.isNotEmpty
              ? e.message
              : 'You are not authorized to access this shop.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      if (e.statusCode != null && e.statusCode! >= 500) {
        throw ApiException(
          message: 'Server error while verifying shop. Please try again.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      rethrow;
    }
  }

  /// Fetches products belonging to the authenticated owner's shop.
  Future<List<Product>> fetchMyProducts() async {
    final response = await _apiClient.get(ApiConstants.myProducts);
    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format while loading products.',
      );
    }

    final productsRaw = response['products'];
    if (productsRaw is! List) {
      return const [];
    }

    return productsRaw
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  /// Uploads a product image via `POST /api/products/upload-image` and returns
  /// the relative `imageUrl` from the backend response.
  Future<String> uploadProductImage(String filePath) async {
    final response = await _apiClient.postMultipart(
      ApiConstants.productUploadImage,
      fileField: 'image',
      filePath: filePath,
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format while uploading image.',
      );
    }

    final imageUrl = response['imageUrl']?.toString().trim() ?? '';
    if (imageUrl.isEmpty) {
      throw const ApiException(
        message: 'Image upload succeeded but no image URL was returned.',
      );
    }

    return imageUrl;
  }

  /// Creates a new product via `POST /api/products`.
  Future<({Product product, String message})> createProduct({
    required String name,
    String? image,
    required String category,
    required double sellingPrice,
    double? offerPrice,
    required String unit,
    required int quantity,
    required String description,
    required bool isAvailable,
  }) async {
    final requestBody = <String, dynamic>{
      'name': name.trim(),
      'image': (image ?? '').trim(),
      'category': category.trim(),
      'sellingPrice': sellingPrice,
      'offerPrice': offerPrice,
      'unit': unit.trim(),
      'quantity': quantity,
      'description': description.trim(),
      'isAvailable': isAvailable,
    };

    debugPrint(
      'POST ${ApiConstants.products} request body: ${jsonEncode(requestBody)}',
    );

    final response = await _apiClient.post(
      ApiConstants.products,
      body: requestBody,
    );

    if (response is! Map<String, dynamic> ||
        response['product'] is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format while creating product.',
      );
    }

    final product = Product.fromJson(
      response['product'] as Map<String, dynamic>,
    );
    final message =
        (response['message'] is String &&
            (response['message'] as String).trim().isNotEmpty)
        ? (response['message'] as String).trim()
        : 'Product created successfully';

    return (product: product, message: message);
  }

  /// Updates an existing product via `PATCH /api/products/:id`.
  Future<({Product product, String message})> updateProduct({
    required String productId,
    required String name,
    String? image,
    required String category,
    required double sellingPrice,
    double? offerPrice,
    required String unit,
    required int quantity,
    required String description,
    required bool isAvailable,
  }) async {
    final response = await _apiClient.patch(
      ApiConstants.productById(productId),
      body: {
        'name': name.trim(),
        'image': (image ?? '').trim(),
        'category': category.trim(),
        'sellingPrice': sellingPrice,
        'offerPrice': offerPrice,
        'unit': unit.trim(),
        'quantity': quantity,
        'description': description.trim(),
        'isAvailable': isAvailable,
      },
    );

    if (response is! Map<String, dynamic> ||
        response['product'] is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format while updating product.',
      );
    }

    final product = Product.fromJson(
      response['product'] as Map<String, dynamic>,
    );
    final message =
        (response['message'] is String &&
            (response['message'] as String).trim().isNotEmpty)
        ? (response['message'] as String).trim()
        : 'Product updated successfully';

    return (product: product, message: message);
  }

  /// Updates only the availability status of a product via `PATCH /api/products/:id`.
  Future<({Product product, String message})> updateAvailability({
    required String productId,
    required bool isAvailable,
  }) async {
    final response = await _apiClient.patch(
      ApiConstants.productById(productId),
      body: {'isAvailable': isAvailable},
    );

    if (response is! Map<String, dynamic> ||
        response['product'] is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format while updating availability.',
      );
    }

    final product = Product.fromJson(
      response['product'] as Map<String, dynamic>,
    );
    final message =
        (response['message'] is String &&
            (response['message'] as String).trim().isNotEmpty)
        ? (response['message'] as String).trim()
        : 'Product updated successfully';

    return (product: product, message: message);
  }

  /// Deletes a product via `DELETE /api/products/:id`.
  Future<String> deleteProduct(String productId) async {
    final response = await _apiClient.delete(
      ApiConstants.productById(productId),
    );

    if (response is Map<String, dynamic> &&
        response['message'] is String &&
        (response['message'] as String).trim().isNotEmpty) {
      return (response['message'] as String).trim();
    }

    return 'Product deleted successfully';
  }
}
