import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pharmacy/core/config/app_config.dart';
import 'package:pharmacy/core/network/auth_interceptor.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/storage/token_storage.dart';

/// Builds the single Dio client used by pharmacy remote data sources.
abstract final class DioFactory {
  static Dio create(
    TokenStorage tokenStorage,
    SessionSignals sessionSignals, {
    bool enableLogging = kDebugMode,
  }) {
    final Map<String, String> headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (AppConfig.baseUrl.contains('ngrok')) {
      headers['ngrok-skip-browser-warning'] = 'true';
    }
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.timeout,
        receiveTimeout: AppConfig.timeout,
        headers: headers,
      ),
    );
    dio.interceptors.add(AuthInterceptor(tokenStorage, sessionSignals));
    if (enableLogging) {
      dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true),
      );
    }
    return dio;
  }
}
