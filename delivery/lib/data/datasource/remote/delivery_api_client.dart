import 'package:dio/dio.dart';
import 'package:delivery/data/dto/delivery/record_delivery_request_dto.dart';
import 'package:delivery/data/dto/delivery/recorded_delivery_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'delivery_api_client.g.dart';

/// Records the single result for one assigned invoice.
@RestApi()
abstract class DeliveryApiClient {
  factory DeliveryApiClient(Dio dio, {String baseUrl}) = _DeliveryApiClient;

  @POST('/driver/deliveries/{invoiceId}/result')
  Future<RecordedDeliveryDto> record(
    @Path('invoiceId') int invoiceId,
    @Body() RecordDeliveryRequestDto body,
  );
}
