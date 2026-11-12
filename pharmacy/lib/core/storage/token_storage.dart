import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the pharmacy access token on the device.
@lazySingleton
class TokenStorage {
  TokenStorage(this._preferences);

  final SharedPreferences _preferences;
  static const String _tokenKey = 'pharmacy_access_token';

  /// Persists the bearer token returned by pharmacy sign-in.
  Future<void> saveToken(String token) {
    return _preferences.setString(_tokenKey, token);
  }

  /// Returns the stored token, or null when the pharmacy is signed out.
  String? readToken() {
    return _preferences.getString(_tokenKey);
  }

  /// Drops the token after the server session is revoked.
  Future<void> clearToken() {
    return _preferences.remove(_tokenKey);
  }
}
