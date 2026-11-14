import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the driver access token on the device.
@lazySingleton
class TokenStorage {
  TokenStorage(this._preferences);

  final SharedPreferences _preferences;
  static const String _tokenKey = 'driver_access_token';

  /// Persists the bearer token returned by driver sign-in.
  Future<void> saveToken(String token) {
    return _preferences.setString(_tokenKey, token);
  }

  /// Returns the stored token, or null when this device has none.
  String? readToken() {
    return _preferences.getString(_tokenKey);
  }

  /// Drops the token on this device.
  Future<void> clearToken() {
    return _preferences.remove(_tokenKey);
  }
}
