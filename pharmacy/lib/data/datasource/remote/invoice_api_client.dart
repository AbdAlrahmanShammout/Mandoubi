import 'package:dio/dio.dart';
import 'package:pharmacy/data/dto/invoice/order_minimum_dto.dart';
import 'package:pharmacy/data/dto/invoice/submit_order_request_dto.dart';
import 'package:pharmacy/data/dto/invoice/submitted_order_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'invoice_api_client.g.dart';

/// Pharmacy order submit. List and detail routes belong to the orders feature.
@RestApi()
abstract class InvoiceApiClient {
  factory InvoiceApiClient(Dio dio, {String baseUrl}) = _InvoiceApiClient;

  @POST('/pharmacy/orders')
  Future<SubmittedOrderDto> submit(@Body() SubmitOrderRequestDto request);

  @GET('/pharmacy/order-minimum')
  Future<OrderMinimumDto> readMinimum();
}
