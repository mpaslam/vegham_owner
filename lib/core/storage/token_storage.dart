import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class TokenStorage {
  TokenStorage({this._prefs});

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> saveToken(String token) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.tokenStorageKey, token);
  }

  Future<String?> getToken() async {
    final prefs = await _instance;
    final token = prefs.getString(AppConstants.tokenStorageKey);
    if (token == null || token.isEmpty) {
      return null;
    }
    return token;
  }

  Future<void> clearToken() async {
    final prefs = await _instance;
    await prefs.remove(AppConstants.tokenStorageKey);
  }

  Future<void> saveUserJson(String userJson) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.userStorageKey, userJson);
  }

  Future<String?> getUserJson() async {
    final prefs = await _instance;
    final raw = prefs.getString(AppConstants.userStorageKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return raw;
  }

  Future<void> clearUser() async {
    final prefs = await _instance;
    await prefs.remove(AppConstants.userStorageKey);
  }

  Future<void> clearSession() async {
    await clearToken();
    await clearUser();
  }

  Future<bool> isOnboardingSeen() async {
    final prefs = await _instance;
    return prefs.getBool(AppConstants.onboardingSeenKey) ?? false;
  }

  Future<void> setOnboardingSeen() async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.onboardingSeenKey, true);
  }
}
