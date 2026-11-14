import 'package:dio/dio.dart';
import 'package:delivery/data/dto/tasks/delivery_task_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'task_api_client.g.dart';

/// Open deliveries for the signed-in driver. Result recording stays off this client.
@RestApi()
abstract class TaskApiClient {
  factory TaskApiClient(Dio dio, {String baseUrl}) = _TaskApiClient;

  @GET('/driver/deliveries')
  Future<List<DeliveryTaskDto>> list();
}
