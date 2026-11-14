import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/network/dio_factory.dart';
import 'package:delivery/core/session/session_signals.dart';
import 'package:delivery/core/storage/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sends the stored driver token as a bearer header', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final TokenStorage storage = TokenStorage(preferences);
    await storage.saveToken('driver-token');
    final Dio dio = DioFactory.create(
      storage,
      SessionSignals(),
      enableLogging: false,
    );
    final _RecordingAdapter adapter = _RecordingAdapter();
    dio.httpClientAdapter = adapter;
    await dio.get<void>('/driver/auth/me');
    expect(adapter.authorization, 'Bearer driver-token');
  });

  test('omits the authorization header on driver sign-in', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final TokenStorage storage = TokenStorage(preferences);
    await storage.saveToken('driver-token');
    final Dio dio = DioFactory.create(
      storage,
      SessionSignals(),
      enableLogging: false,
    );
    final _RecordingAdapter adapter = _RecordingAdapter();
    dio.httpClientAdapter = adapter;
    await dio.post<void>('/driver/auth/sign-in');
    expect(adapter.authorization, isNull);
  });
}

class _RecordingAdapter implements HttpClientAdapter {
  String? authorization;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authorization = options.headers['Authorization'] as String?;
    return ResponseBody.fromString('{}', 200);
  }

  @override
  void close({bool force = false}) {}
}
