import 'package:cms/core/storage/secure_storage.dart';

class TokenManager {
  static String? _accessToken;
  static String? _refreshToken;

  static Future<void> init() async {
    _accessToken = await SecureStorage.getAccessToken();
    _refreshToken = await SecureStorage.getRefreshToken();
  }

  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;

  static Future<void> setTokens(String access, String refresh) async {
    _accessToken = access;
    _refreshToken = refresh;
    await SecureStorage.saveTokens(access, refresh);
  }

  static Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    await SecureStorage.clear();
  }
}
