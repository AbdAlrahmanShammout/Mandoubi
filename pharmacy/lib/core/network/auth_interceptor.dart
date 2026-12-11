import 'package:dio/dio.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/storage/token_storage.dart';

/// Attaches the pharmacy access token and clears it when the server rejects it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, this._sessionSignals);

  final TokenStorage _tokenStorage;
  final SessionSignals _sessionSignals;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final bool isSignIn = options.path.endsWith('/auth/sign-in');
    final String? token = _tokenStorage.readToken();
    if (!isSignIn && token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final bool isSignIn = err.requestOptions.path.endsWith('/auth/sign-in');
    final bool isSignOut = err.requestOptions.path.endsWith('/auth/sign-out');
    final bool rejected = err.response?.statusCode == 401;
    if (!isSignIn && !isSignOut && rejected) {
      _tokenStorage.clearToken();
      _tokenStorage.markSessionEnded();
      _sessionSignals.revoke();
    }
    handler.next(err);
  }
}
