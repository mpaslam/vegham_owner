import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../constants/api_constants.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({
    required this._tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
  }) : _httpClient = httpClient ?? http.Client(),
       _hasCustomHttpClient = httpClient != null,
       _hasExplicitBaseUrl =
           baseUrl != null ||
           const String.fromEnvironment('API_BASE_URL').isNotEmpty,
       _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConstants.baseUrl);

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  final bool _hasCustomHttpClient;
  final bool _hasExplicitBaseUrl;
  final String _baseUrl;
  String? _resolvedBaseUrl;

  static String _normalizeBaseUrl(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  Future<String> _getEffectiveBaseUrl() async {
    if (_resolvedBaseUrl != null) {
      return _resolvedBaseUrl!;
    }

    if (_hasCustomHttpClient || _hasExplicitBaseUrl || !Platform.isAndroid) {
      return _resolvedBaseUrl = _baseUrl;
    }

    final parsed = Uri.tryParse(_baseUrl);
    if (parsed != null && parsed.host == '10.0.2.2') {
      final port = parsed.hasPort ? parsed.port : 80;
      try {
        final socket = await Socket.connect(
          '127.0.0.1',
          port,
          timeout: const Duration(milliseconds: 400),
        );
        socket.destroy();
        _resolvedBaseUrl = parsed.replace(host: '127.0.0.1').toString();
        _logDebug('Using USB-forwarded host 127.0.0.1:$port');
        return _resolvedBaseUrl!;
      } catch (_) {
        // Fall back to 10.0.2.2 for Android Emulator.
      }
    }

    return _resolvedBaseUrl = _baseUrl;
  }

  Uri _buildUri(
    String baseUrl,
    String endpoint, [
    Map<String, String>? queryParameters,
  ]) {
    final normalizedEndpoint = endpoint.startsWith('/')
        ? endpoint
        : '/$endpoint';
    final uri = Uri.parse('$baseUrl$normalizedEndpoint');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _buildHeaders({
    required bool requiresAuth,
    Map<String, String>? extraHeaders,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?extraHeaders,
    };

    if (requiresAuth) {
      final token = await _tokenStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  Future<dynamic> get(
    String endpoint, {
    bool requiresAuth = true,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) {
    return _send(
      method: 'GET',
      endpoint: endpoint,
      requiresAuth: requiresAuth,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  Future<dynamic> post(
    String endpoint, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) {
    return _send(
      method: 'POST',
      endpoint: endpoint,
      body: body,
      requiresAuth: requiresAuth,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  Future<dynamic> patch(
    String endpoint, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) {
    return _send(
      method: 'PATCH',
      endpoint: endpoint,
      body: body,
      requiresAuth: requiresAuth,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  Future<dynamic> delete(
    String endpoint, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) {
    return _send(
      method: 'DELETE',
      endpoint: endpoint,
      body: body,
      requiresAuth: requiresAuth,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Sends a `multipart/form-data` POST request with a single file field.
  ///
  /// Does not manually set `Content-Type` so [http.MultipartRequest] can
  /// generate the multipart boundary automatically.
  Future<dynamic> postMultipart(
    String endpoint, {
    required String fileField,
    required String filePath,
    bool requiresAuth = true,
    Map<String, String>? fields,
    Map<String, String>? headers,
  }) async {
    final baseUrl = await _getEffectiveBaseUrl();
    final uri = _buildUri(baseUrl, endpoint);

    _logDebug('POST (multipart) $uri');

    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';
      if (headers != null && headers.isNotEmpty) {
        request.headers.addAll(headers);
      }

      if (requiresAuth) {
        final token = await _tokenStorage.getToken();
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
      }

      if (fields != null && fields.isNotEmpty) {
        request.fields.addAll(fields);
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          contentType: _inferMediaType(filePath),
        ),
      );

      final streamedResponse = await _httpClient
          .send(request)
          .timeout(ApiConstants.timeout);
      final response = await http.Response.fromStream(
        streamedResponse,
      ).timeout(ApiConstants.timeout);

      return _handleResponse('POST', uri, response);
    } on TimeoutException {
      _logDebug(
        'POST (multipart) $uri -> TIMEOUT (${ApiConstants.timeout.inSeconds}s)',
      );
      throw const ApiException(
        message: 'Upload timed out. Please check your connection and retry.',
      );
    } on SocketException catch (e) {
      _logDebug('POST (multipart) $uri -> SOCKET_ERROR: ${e.message}');
      throw const ApiException(
        message: 'Unable to reach server. Please check your network.',
      );
    } on http.ClientException catch (e) {
      _logDebug('POST (multipart) $uri -> CLIENT_ERROR: ${e.message}');
      throw ApiException(message: 'Network error: ${e.message}');
    } on FormatException catch (e) {
      _logDebug('POST (multipart) $uri -> FORMAT_ERROR: ${e.message}');
      throw const ApiException(
        message: 'Received an invalid response format from the server.',
      );
    }
  }

  Future<dynamic> _send({
    required String method,
    required String endpoint,
    Object? body,
    required bool requiresAuth,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) async {
    final baseUrl = await _getEffectiveBaseUrl();
    final uri = _buildUri(baseUrl, endpoint, queryParameters);
    final requestHeaders = await _buildHeaders(
      requiresAuth: requiresAuth,
      extraHeaders: headers,
    );
    final encodedBody = body == null ? null : jsonEncode(body);

    _logDebug('$method $uri');

    try {
      final http.Response response;
      switch (method) {
        case 'GET':
          response = await _httpClient
              .get(uri, headers: requestHeaders)
              .timeout(ApiConstants.timeout);
        case 'POST':
          response = await _httpClient
              .post(uri, headers: requestHeaders, body: encodedBody)
              .timeout(ApiConstants.timeout);
        case 'PATCH':
          response = await _httpClient
              .patch(uri, headers: requestHeaders, body: encodedBody)
              .timeout(ApiConstants.timeout);
        case 'DELETE':
          response = await _httpClient
              .delete(uri, headers: requestHeaders, body: encodedBody)
              .timeout(ApiConstants.timeout);
        default:
          throw ApiException(message: 'Unsupported HTTP method: $method');
      }

      return _handleResponse(method, uri, response);
    } on TimeoutException {
      _logDebug('$method $uri -> TIMEOUT (${ApiConstants.timeout.inSeconds}s)');
      throw const ApiException(
        message: 'Request timed out. Please check your connection and retry.',
      );
    } on SocketException catch (e) {
      _logDebug('$method $uri -> SOCKET_ERROR: ${e.message}');
      throw const ApiException(
        message: 'Unable to reach server. Please check your network.',
      );
    } on http.ClientException catch (e) {
      _logDebug('$method $uri -> CLIENT_ERROR: ${e.message}');
      throw ApiException(message: 'Network error: ${e.message}');
    } on FormatException catch (e) {
      _logDebug('$method $uri -> FORMAT_ERROR: ${e.message}');
      throw const ApiException(
        message: 'Received an invalid response format from the server.',
      );
    }
  }

  dynamic _handleResponse(String method, Uri uri, http.Response response) {
    final statusCode = response.statusCode;
    final dynamic decoded = response.body.isEmpty
        ? null
        : jsonDecode(response.body);

    _logDebug('$method $uri -> $statusCode ${_sanitizeForLog(decoded)}');

    if (statusCode >= 200 && statusCode < 300) {
      return decoded;
    }

    String message = 'Request failed with status $statusCode';
    if (decoded is Map<String, dynamic>) {
      final serverMessage = decoded['message'] ?? decoded['error'];
      if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        message = serverMessage.trim();
      }
    }

    _logDebug('$method $uri -> API_EXCEPTION ($statusCode): $message');

    throw ApiException(message: message, statusCode: statusCode, data: decoded);
  }

  static const Set<String> _sensitiveKeys = {
    'token',
    'accesstoken',
    'refreshtoken',
    'jwt',
    'password',
    'authorization',
    'secret',
  };

  String _sanitizeForLog(dynamic decoded) {
    if (decoded == null) {
      return '<empty>';
    }
    try {
      final sanitized = _redactSensitive(decoded);
      final encoded = jsonEncode(sanitized);
      if (encoded.length > 500) {
        return '${encoded.substring(0, 500)}...<truncated>';
      }
      return encoded;
    } catch (_) {
      return '<unserializable>';
    }
  }

  dynamic _redactSensitive(dynamic value) {
    if (value is Map) {
      return value.map((key, val) {
        final keyStr = key.toString();
        if (_sensitiveKeys.contains(keyStr.toLowerCase())) {
          return MapEntry(keyStr, '[REDACTED]');
        }
        return MapEntry(keyStr, _redactSensitive(val));
      });
    }
    if (value is List) {
      return value.map(_redactSensitive).toList();
    }
    return value;
  }

  static MediaType? _inferMediaType(String filePath) {
    final dotIndex = filePath.lastIndexOf('.');
    final ext = dotIndex >= 0 && dotIndex < filePath.length - 1
        ? filePath.substring(dotIndex + 1).toLowerCase()
        : '';

    return switch (ext) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      _ => null,
    };
  }

  void _logDebug(String message) {
    if (kDebugMode) {
      debugPrint('[ApiClient] $message');
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
