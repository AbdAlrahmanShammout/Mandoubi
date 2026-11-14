import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/delivery_api_client.dart';
import 'package:delivery/data/dto/delivery/record_delivery_request_dto.dart';
import 'package:delivery/data/dto/delivery/recorded_delivery_dto.dart';

/// Remote call that stores one delivery result.
@lazySingleton
class DeliveryRemoteDataSource {
  DeliveryRemoteDataSource(this._apiClient);

  final DeliveryApiClient _apiClient;

  Future<RecordedDeliveryDto> record({
    required int invoiceId,
    required RecordDeliveryRequestDto body,
  }) {
    return _apiClient.record(invoiceId, body);
  }
}
