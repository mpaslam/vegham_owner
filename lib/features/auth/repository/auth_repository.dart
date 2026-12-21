import 'dart:convert';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_user.dart';

/// Repository responsible for owner authentication API calls and session lifecycle.
class AuthRepository {
  AuthRepository({required this._apiClient, required this._tokenStorage});

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  ApiClient get apiClient => _apiClient;
  TokenStorage get tokenStorage => _tokenStorage;

  /// Authenticates an owner with [email] and [password].
  ///
  /// Saves the JWT and user info only when the account role is `owner`.
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.login,
      requiresAuth: false,
      body: {'email': email.trim(), 'password': password},
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format from login server.',
      );
    }

    final token = response['token'];
    final userRaw = response['user'];

    if (token is! String || token.isEmpty || userRaw is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Login response did not include valid session data.',
      );
    }

    final user = AuthUser.fromJson(userRaw);
    if (!user.isOwner) {
      await _tokenStorage.clearSession();
      throw const ApiException(
        message: 'Access denied. Only shop owner accounts can sign in.',
        statusCode: 403,
      );
    }

    await _tokenStorage.saveToken(token);
    await _tokenStorage.saveUserJson(jsonEncode(user.toJson()));
    return user;
  }

  /// Registers a new shop owner account with [name], [email], and [password].
  ///
  /// Returns the server confirmation message without persisting a login session.
  Future<String> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.register,
      requiresAuth: false,
      body: {'name': name.trim(), 'email': email.trim(), 'password': password},
    );

    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }

    return 'Owner registered successfully';
  }

  /// Clears the persisted JWT token and user session.
  Future<void> logout() async {
    await _tokenStorage.clearSession();
  }

  /// Restores an existing owner session if a valid, non-expired JWT exists.
  ///
  /// Clears invalid, expired, or non-owner sessions and returns `null`.
  Future<AuthUser?> checkSession() async {
    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      await _tokenStorage.clearSession();
      return null;
    }

    final payload = _decodeJwtPayload(token);
    if (payload == null) {
      await _tokenStorage.clearSession();
      return null;
    }

    final exp = payload['exp'];
    if (exp is num) {
      final expiryMs = (exp * 1000).toInt();
      if (DateTime.now().millisecondsSinceEpoch >= expiryMs) {
        await _tokenStorage.clearSession();
        return null;
      }
    }

    final tokenRole = payload['role'];
    if (tokenRole is String && tokenRole.toLowerCase() != 'owner') {
      await _tokenStorage.clearSession();
      return null;
    }

    final storedUserJson = await _tokenStorage.getUserJson();
    if (storedUserJson != null) {
      try {
        final decoded = jsonDecode(storedUserJson);
        if (decoded is Map<String, dynamic>) {
          final user = AuthUser.fromJson(decoded);
          if (!user.isOwner) {
            await _tokenStorage.clearSession();
            return null;
          }
          return user;
        }
      } catch (_) {
        await _tokenStorage.clearSession();
        return null;
      }
    }

    final id = payload['id']?.toString() ?? '';
    if (id.isNotEmpty &&
        tokenRole is String &&
        tokenRole.toLowerCase() == 'owner') {
      return AuthUser(id: id, name: '', email: '', role: 'owner');
    }

    await _tokenStorage.clearSession();
    return null;
  }

  Map<String, dynamic>? _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }
      final normalized = base64Url.normalize(parts[1]);
      final decodedBytes = base64Url.decode(normalized);
      final decodedString = utf8.decode(decodedBytes);
      final payload = jsonDecode(decodedString);
      if (payload is Map<String, dynamic>) {
        return payload;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
