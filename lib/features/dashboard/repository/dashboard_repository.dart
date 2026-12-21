import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/dashboard_data.dart';
import '../models/dashboard_product.dart';
import '../models/owner_shop.dart';

/// Repository responsible for fetching the owner's shop and product data.
class DashboardRepository {
  DashboardRepository({required this._apiClient});

  final ApiClient _apiClient;
  Future<OwnerShop?>? _inFlightShopRequest;

  /// Fetches the authenticated owner's shop from `GET /api/shops/my-shop`.
  ///
  /// Deduplicates concurrent in-flight requests and handles 200, 401, 403, 404,
  /// and 500+ responses explicitly.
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
          message: 'Unexpected response format while loading shop details.',
        );
      }

      final shopRaw = response['shop'];
      if (shopRaw is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Shop details were missing from the server response.',
        );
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
          message: 'Server error while loading shop details. Please try again.',
          statusCode: e.statusCode,
          data: e.data,
        );
      }
      rethrow;
    }
  }

  /// Fetches the owner's products from `GET /api/products/my-products`.
  Future<List<DashboardProduct>> fetchMyProducts() async {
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
        .map(DashboardProduct.fromJson)
        .toList();
  }

  /// Fetches shop and product data needed for the dashboard.
  ///
  /// Skips product fetching when the shop is not yet approved, and handles
  /// non-auth product fetch errors gracefully so shop status remains visible.
  Future<DashboardData> fetchDashboardData() async {
    final shop = await fetchMyShop();
    if (shop == null) {
      return const DashboardData(shop: null, products: []);
    }

    if (!shop.isApproved) {
      return DashboardData(shop: shop, products: const []);
    }

    try {
      final products = await fetchMyProducts();
      return DashboardData(shop: shop, products: products);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        rethrow;
      }
      return DashboardData(
        shop: shop,
        products: const [],
        productsError: e.message,
      );
    } catch (_) {
      return DashboardData(
        shop: shop,
        products: const [],
        productsError: 'Unable to load products right now.',
      );
    }
  }
}
