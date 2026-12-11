import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/network/dio_factory.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/storage/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sends the stored pharmacy token as a bearer header', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final TokenStorage storage = TokenStorage(preferences);
    await storage.saveToken('pharmacy-token');
    final Dio dio = DioFactory.create(
      storage,
      SessionSignals(),
      enableLogging: false,
    );
    final _RecordingAdapter adapter = _RecordingAdapter();
    dio.httpClientAdapter = adapter;
    await dio.get<void>('/pharmacy/auth/me');
    expect(adapter.authorization, 'Bearer pharmacy-token');
  });

  test('omits the authorization header when no token is stored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final Dio dio = DioFactory.create(
      TokenStorage(preferences),
      SessionSignals(),
      enableLogging: false,
    );
    final _RecordingAdapter adapter = _RecordingAdapter();
    dio.httpClientAdapter = adapter;
    await dio.get<void>('/pharmacy/products');
    expect(adapter.authorization, isNull);
  });

  test('a rejected session clears the token and remembers why', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final TokenStorage storage = TokenStorage(preferences);
    await storage.saveToken('pharmacy-token');
    final SessionSignals signals = SessionSignals();
    var revoked = false;
    signals.revoked.listen((_) => revoked = true);
    final Dio dio = DioFactory.create(storage, signals, enableLogging: false);
    dio.httpClientAdapter = _StatusAdapter(401);
    await expectLater(
      dio.get<void>('/pharmacy/orders'),
      throwsA(isA<DioException>()),
    );
    expect(storage.readToken(), isNull);
    expect(storage.readSessionEnded(), isTrue);
    expect(revoked, isTrue);
  });
}

class _StatusAdapter implements HttpClientAdapter {
  _StatusAdapter(this.statusCode);

  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString('{}', statusCode);
  }

  @override
  void close({bool force = false}) {}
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
