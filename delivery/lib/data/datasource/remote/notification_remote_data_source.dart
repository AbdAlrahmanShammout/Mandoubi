import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/data/dto/notifications/notification_dto.dart';

/// Driver inbox and its read state.
@lazySingleton
class NotificationRemoteDataSource {
  NotificationRemoteDataSource(this._dio);

  final Dio _dio;

  Future<NotificationPageDto> list({
    required int limit,
    required int offset,
  }) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/driver/notifications',
      queryParameters: <String, Object>{'limit': limit, 'offset': offset},
    );
    return NotificationPageDto.fromJson(_object(response.data));
  }

  Future<int> countUnread() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/driver/notifications/unread-count',
    );
    return _int(_object(response.data)['count']);
  }

  Future<void> markRead(int id) async {
    await _dio.post<dynamic>('/driver/notifications/$id/read');
  }

  Future<int> markAllRead() async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      '/driver/notifications/read',
    );
    return _int(_object(response.data)['updated']);
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map(
      (Object? key, Object? item) => MapEntry(key.toString(), item),
    );
  }
  throw const FormatException('Expected a JSON object');
}

int _int(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Expected a number, received $value');
}
