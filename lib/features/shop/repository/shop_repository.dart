import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/shop_model.dart';

/// Repository responsible for shop registration and fetching the owner's shop.
class ShopRepository {
  ShopRepository({required this._apiClient});

  final ApiClient _apiClient;
  Future<ShopModel?>? _inFlightShopRequest;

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
}
