import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the pharmacy access token on the device.
@lazySingleton
class TokenStorage {
  TokenStorage(this._preferences);

  final SharedPreferences _preferences;
  static const String _tokenKey = 'pharmacy_access_token';
  static const String _sessionEndedKey = 'pharmacy_session_ended';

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
