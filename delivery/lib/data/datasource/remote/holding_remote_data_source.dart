import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/data/dto/holdings/cash_position_dto.dart';

/// Cash position for the signed-in driver.
@lazySingleton
class HoldingRemoteDataSource {
  HoldingRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CashPositionDto> readPosition() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/driver/settlement',
    );
    return CashPositionDto.fromJson(_object(response.data));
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
