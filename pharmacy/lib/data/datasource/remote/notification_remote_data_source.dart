import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/dto/notifications/notification_dto.dart';

/// Pharmacy inbox, read state, and the statement a payment notice opens.
@lazySingleton
class NotificationRemoteDataSource {
  NotificationRemoteDataSource(this._dio);

  final Dio _dio;

  Future<NotificationPageDto> list({
    required int limit,
    required int offset,
  }) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/pharmacy/notifications',
      queryParameters: <String, Object>{'limit': limit, 'offset': offset},
    );
    return NotificationPageDto.fromJson(_object(response.data));
  }

  Future<int> countUnread() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/pharmacy/notifications/unread-count',
    );
    return _int(_object(response.data)['count']);
  }

  Future<void> markRead(int id) async {
    await _dio.post<dynamic>('/pharmacy/notifications/$id/read');
  }

  Future<int> markAllRead() async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      '/pharmacy/notifications/read',
    );
    return _int(_object(response.data)['updated']);
  }

  Future<int> readInvoiceOrderId(int invoiceId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/pharmacy/invoices/$invoiceId',
    );
    return _int(_object(response.data)['orderId']);
  }

  Future<StatementSummaryDto> readStatement() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/pharmacy/statement',
    );
    return StatementSummaryDto.fromJson(_object(response.data));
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
