class ApiConstants {
  ApiConstants._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5001/api',
  );

  static const Duration timeout = Duration(seconds: 15);
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String shops = '/shops';
  static const String myShop = '/shops/my-shop';
  static const String shopUploadImage = '/shops/upload-image';
  static const String products = '/products';
  static const String myProducts = '/products/my-products';
  static const String productUploadImage = '/products/upload-image';
  static String productById(String id) => '/products/$id';

  /// Resolves a relative backend image path (e.g. `/api/products/images/123`)
  /// against [baseUrl] without duplicating `/api`.
  static String resolveImageUrl(String? path) {
    final trimmed = path?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '';
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    final baseUri = Uri.tryParse(normalizedBase);

    if (baseUri != null &&
        baseUri.hasScheme &&
        baseUri.authority.isNotEmpty &&
        (normalizedPath == '/api' || normalizedPath.startsWith('/api/'))) {
      return '${baseUri.scheme}://${baseUri.authority}$normalizedPath';
    }

    return '$normalizedBase$normalizedPath';
  }
}
