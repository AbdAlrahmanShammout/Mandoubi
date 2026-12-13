import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the pharmacy access token and refresh token on the device.
@lazySingleton
class TokenStorage {
  TokenStorage(this._preferences);

  final SharedPreferences _preferences;
  static const String _tokenKey = 'pharmacy_access_token';
  static const String _refreshTokenKey = 'pharmacy_refresh_token';
  static const String _sessionEndedKey = 'pharmacy_session_ended';

  /// Persists the bearer token returned by pharmacy sign-in.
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

  /// Returns the stored access token, or null when the pharmacy is signed out.
  String? readToken() {
    return _preferences.getString(_tokenKey);
  }

  /// Returns the stored refresh token, or null when this device has none.
  String? readRefreshToken() {
    return _preferences.getString(_refreshTokenKey);
  }

  /// Drops the access token and the refresh token.
  Future<void> clearToken() async {
    await _preferences.remove(_tokenKey);
    await _preferences.remove(_refreshTokenKey);
  }

  /// Remembers that the server rejected the session, so the next screen can say why.
  Future<void> markSessionEnded() {
    return _preferences.setBool(_sessionEndedKey, true);
  }

  /// Whether the last session ended because the server rejected it.
  bool readSessionEnded() {
    return _preferences.getBool(_sessionEndedKey) ?? false;
  }

  /// Forgets the ended-session notice after a new sign-in or a chosen sign-out.
  Future<void> clearSessionEnded() {
    return _preferences.remove(_sessionEndedKey);
  }
}
