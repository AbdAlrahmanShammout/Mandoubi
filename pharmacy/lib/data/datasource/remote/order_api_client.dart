import 'package:dio/dio.dart';
import 'package:pharmacy/data/dto/orders/pharmacy_order_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'order_api_client.g.dart';

/// Pharmacy order history. Submit stays on the invoice client.
@RestApi()
abstract class OrderApiClient {
  factory OrderApiClient(Dio dio, {String baseUrl}) = _OrderApiClient;

  @GET('/pharmacy/orders')
  Future<List<PharmacyOrderDto>> list();

  @GET('/pharmacy/orders/{id}')
  Future<PharmacyOrderDto> read(@Path('id') int id);
}
