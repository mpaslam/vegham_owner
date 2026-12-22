import 'dart:io';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/business_hours_model.dart';
import '../models/shop_model.dart';

/// Maximum allowed shop image size in bytes (5 MB).
const int kMaxShopImageBytes = 5 * 1024 * 1024;

/// Allowed image extensions for shop image upload.
const Set<String> kAllowedShopImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

/// Repository responsible for shop registration, image upload, fetching, and updates.
class ShopRepository {
  ShopRepository({required this._apiClient});

  final ApiClient _apiClient;
  Future<ShopModel?>? _inFlightShopRequest;

  /// Validates a local image file before upload (format & 5 MB size limit).
  Future<void> validateShopImageFile(String filePath) async {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty) {
      throw const ApiException(message: 'Please select an image file.');
    }

    final dotIndex = trimmed.lastIndexOf('.');
    final ext = dotIndex >= 0
        ? trimmed.substring(dotIndex + 1).toLowerCase()
        : '';
    if (!kAllowedShopImageExtensions.contains(ext)) {
      throw const ApiException(
        message: 'Unsupported image format. Please choose JPG, PNG, or WEBP.',
      );
    }

    final file = File(trimmed);
    if (!await file.exists()) {
      throw const ApiException(
        message: 'Selected image file could not be found.',
      );
    }

    final sizeBytes = await file.length();
    if (sizeBytes > kMaxShopImageBytes) {
      throw const ApiException(
        message: 'Image size exceeds 5 MB. Please choose a smaller image.',
      );
    }
  }

  /// Uploads a shop image via `POST /api/shops/upload-image` (GridFS)
  /// and returns the relative `imageUrl` (e.g. `/api/shops/images/<id>`).
  Future<String> uploadShopImage(String filePath) async {
    await validateShopImageFile(filePath);

    try {
      final response = await _apiClient.postMultipart(
        ApiConstants.shopUploadImage,
        fileField: 'image',
        filePath: filePath,
      );

      if (response is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Unexpected response format while uploading shop image.',
        );
      }

      final imageUrl = response['imageUrl']?.toString().trim() ?? '';
      if (imageUrl.isEmpty) {
        throw const ApiException(
          message: 'Image upload succeeded but no image URL was returned.',
        );
      }

      return imageUrl;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        throw ApiException(
          message: 'Your session has expired. Please sign in again.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      rethrow;
    }
  }

  /// Fetches the authenticated owner's shop from `GET /api/shops/my-shop`.
  ///
  /// Returns `null` only when the backend responds with 404 (no shop found).
  Future<ShopModel?> getMyShop() {
    final inFlight = _inFlightShopRequest;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _getMyShopInternal().whenComplete(() {
      _inFlightShopRequest = null;
    });
    _inFlightShopRequest = future;
    return future;
  }

  Future<ShopModel?> _getMyShopInternal() async {
    try {
      final response = await _apiClient.get(ApiConstants.myShop);
      if (response is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Unexpected response format while loading shop details.',
        );
      }

      final shopRaw = response['shop'];
      if (shopRaw is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Shop details were missing from the server response.',
        );
      }

      return ShopModel.fromJson(shopRaw);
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
              : 'You are not authorized to access shop details.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      if (e.statusCode != null && e.statusCode! >= 500) {
        throw ApiException(
          message: 'Server error while loading shop details. Please try again.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      rethrow;
    }
  }

  /// Registers a new shop via `POST /api/shops`.
  Future<({ShopModel shop, String message})> registerShop({
    required String shopName,
    required String ownerName,
    required String phone,
    required String category,
    required String address,
    required String deliveryZone,
    String? email,
    String? shopImage,
    BusinessHoursModel? businessHours,
  }) async {
    final body = <String, dynamic>{
      'shopName': shopName.trim(),
      'ownerName': ownerName.trim(),
      'phone': phone.trim(),
      'category': category.trim(),
      'address': address.trim(),
      'deliveryZone': deliveryZone.trim(),
    };

    if (email != null && email.trim().isNotEmpty) {
      body['email'] = email.trim();
    }

    if (shopImage != null && shopImage.trim().isNotEmpty) {
      body['shopImage'] = shopImage.trim();
    }

    if (businessHours != null) {
      body['businessHours'] = businessHours.toJson();
    }

    final response = await _apiClient.post(ApiConstants.shops, body: body);

    if (response is! Map<String, dynamic> ||
        response['shop'] is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format while registering shop.',
      );
    }

    final shop = ShopModel.fromJson(response['shop'] as Map<String, dynamic>);
    final message =
        (response['message'] is String &&
            (response['message'] as String).trim().isNotEmpty)
        ? (response['message'] as String).trim()
        : 'Shop registered successfully. Waiting for admin approval.';

    return (shop: shop, message: message);
  }

  /// Updates the authenticated owner's shop via `PATCH /api/shops/my-shop`.
  Future<({ShopModel shop, String message})> updateMyShop({
    required String shopName,
    required String ownerName,
    required String phone,
    required String category,
    required String address,
    required String deliveryZone,
    String? email,
    String? shopImage,
    required BusinessHoursModel businessHours,
  }) async {
    final body = <String, dynamic>{
      'shopName': shopName.trim(),
      'ownerName': ownerName.trim(),
      'phone': phone.trim(),
      'category': category.trim(),
      'address': address.trim(),
      'deliveryZone': deliveryZone.trim(),
      'businessHours': businessHours.toJson(),
    };

    if (email != null && email.trim().isNotEmpty) {
      body['email'] = email.trim();
    }

    if (shopImage != null) {
      body['shopImage'] = shopImage.trim();
    }

    try {
      final response = await _apiClient.patch(ApiConstants.myShop, body: body);

      if (response is! Map<String, dynamic> ||
          response['shop'] is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Unexpected response format while updating shop details.',
        );
      }

      final shop = ShopModel.fromJson(response['shop'] as Map<String, dynamic>);
      final message =
          (response['message'] is String &&
              (response['message'] as String).trim().isNotEmpty)
          ? (response['message'] as String).trim()
          : 'Shop details updated successfully.';

      return (shop: shop, message: message);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        throw ApiException(
          message: 'Your session has expired. Please sign in again.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      rethrow;
    }
  }
}
