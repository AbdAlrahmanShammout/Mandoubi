import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the driver access token and refresh token on the device.
@lazySingleton
class TokenStorage {
  TokenStorage(this._preferences);

  final SharedPreferences _preferences;
  static const String _tokenKey = 'driver_access_token';
  static const String _refreshTokenKey = 'driver_refresh_token';

  /// Persists the bearer token returned by driver sign-in.
  Future<void> saveToken(String token) {
    return _preferences.setString(_tokenKey, token);
  }

  /// Persists the access token and the refresh token together.
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _preferences.setString(_tokenKey, accessToken);
    await _preferences.setString(_refreshTokenKey, refreshToken);
  }

  /// Returns the stored access token, or null when this device has none.
  String? readToken() {
    return _preferences.getString(_tokenKey);
  }

  /// Returns the stored refresh token, or null when this device has none.
  String? readRefreshToken() {
    return _preferences.getString(_refreshTokenKey);
  }

  /// Drops the access token and the refresh token on this device.
  Future<void> clearToken() async {
    await _preferences.remove(_tokenKey);
    await _preferences.remove(_refreshTokenKey);
  }
}
