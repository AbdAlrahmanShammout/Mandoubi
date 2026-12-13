import 'dart:async';

import 'package:dio/dio.dart';
import 'package:pharmacy/core/config/app_config.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/storage/token_storage.dart';

const String _authRetriedExtra = 'authRetried';

/// Attaches the pharmacy access token and renews it once when the server rejects it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, this._sessionSignals, this._dio);

  final TokenStorage _tokenStorage;
  final SessionSignals _sessionSignals;
  final Dio _dio;
  Future<void>? _refreshing;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final String? token = _tokenStorage.readToken();
    if (!_isPublic(options.path) && token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    unawaited(_handleError(err, handler));
  }

  bool _isPublic(String path) {
    return path.endsWith('/auth/sign-in') || path.endsWith('/auth/refresh');
  }

  Future<void> _handleError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_shouldRefresh(err)) {
      if (_shouldEndSession(err)) {
        await _endSession();
      }
      handler.next(err);
      return;
    }
    try {
      await _refreshOnce();
      final Response<dynamic> response = await _retry(err.requestOptions);
      handler.resolve(response);
    } on DioException catch (refreshError) {
      if (refreshError.response?.statusCode == 401) {
        await _endSession();
        handler.next(err);
        return;
      }
      handler.next(refreshError);
    } catch (_) {
      await _endSession();
      handler.next(err);
    }
  }

  bool _shouldRefresh(DioException err) {
    final String? refreshToken = _tokenStorage.readRefreshToken();
    final bool hasRefreshToken = refreshToken != null && refreshToken.isNotEmpty;
    return err.response?.statusCode == 401 &&
        err.requestOptions.extra[_authRetriedExtra] != true &&
        !_isPublic(err.requestOptions.path) &&
        hasRefreshToken;
  }

  bool _shouldEndSession(DioException err) {
    final String path = err.requestOptions.path;
    final bool isSignIn = path.endsWith('/auth/sign-in');
    final bool isRefresh = path.endsWith('/auth/refresh');
    return err.response?.statusCode == 401 && !isSignIn && !isRefresh;
  }

  Future<void> _refreshOnce() {
    final Future<void>? current = _refreshing;
    if (current != null) {
      return current;
    }
    final Future<void> created = _exchangeRefreshToken().whenComplete(() {
      _refreshing = null;
    });
    _refreshing = created;
    return created;
  }

  Future<void> _exchangeRefreshToken() async {
    final String? refreshToken = _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw StateError('The pharmacy refresh token is missing');
    }
    final Response<Map<String, dynamic>> response = await _dio
        .post<Map<String, dynamic>>(
          '${AppConfig.pharmacyPrefix}/auth/refresh',
          data: <String, String>{'refreshToken': refreshToken},
        );
    final Map<String, dynamic>? body = response.data;
    final String? accessToken = body?['accessToken'] as String?;
    final String? nextRefreshToken = body?['refreshToken'] as String?;
    if (accessToken == null ||
        accessToken.isEmpty ||
        nextRefreshToken == null ||
        nextRefreshToken.isEmpty) {
      throw StateError('The pharmacy refresh response is incomplete');
    }
    await _tokenStorage.saveSession(
      accessToken: accessToken,
      refreshToken: nextRefreshToken,
    );
  }

  Future<Response<dynamic>> _retry(RequestOptions options) {
    options.extra[_authRetriedExtra] = true;
    final String? accessToken = _tokenStorage.readToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    return _dio.fetch<dynamic>(options);
  }

  Future<void> _endSession() async {
    await _tokenStorage.clearToken();
    await _tokenStorage.markSessionEnded();
    _sessionSignals.revoke();
  }
}
