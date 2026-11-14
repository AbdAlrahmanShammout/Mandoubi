import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/task_api_client.dart';
import 'package:delivery/data/dto/tasks/delivery_task_dto.dart';

/// Remote calls for assigned deliveries.
@lazySingleton
class TaskRemoteDataSource {
  TaskRemoteDataSource(this._apiClient);

  final TaskApiClient _apiClient;

  Future<List<DeliveryTaskDto>> list() {
    return _apiClient.list();
  }
}
