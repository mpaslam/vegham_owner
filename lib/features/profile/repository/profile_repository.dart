import 'dart:convert';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../../auth/models/auth_user.dart';
import '../../shop/repository/shop_repository.dart';
import '../models/profile_model.dart';

/// Repository responsible for assembling the owner's profile from auth & shop data.
class ProfileRepository {
  ProfileRepository({
    required this._tokenStorage,
    required this._shopRepository,
  });

  final TokenStorage _tokenStorage;
  final ShopRepository _shopRepository;

  /// Loads the authenticated owner's account details and registered shop.
  Future<ProfileModel> loadProfile({AuthUser? currentUser}) async {
    final user = currentUser ?? await _readStoredUser();
    if (user == null) {
      throw const ApiException(
        message: 'Your session has expired. Please sign in again.',
        statusCode: 401,
      );
    }

    final shop = await _shopRepository.getMyShop();
    return ProfileModel(user: user, shop: shop);
  }

  Future<AuthUser?> _readStoredUser() async {
    final raw = await _tokenStorage.getUserJson();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthUser.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
