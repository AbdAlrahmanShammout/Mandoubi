import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/task_remote_data_source.dart';
import 'package:delivery/data/dto/tasks/delivery_task_dto.dart';
import 'package:delivery/data/network/dio_failure_mapper.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/task_repository.dart';

/// Reads open assignments and keeps the server order.
@LazySingleton(as: TaskRepository)
class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._remoteDataSource);

  final TaskRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    try {
      final List<DeliveryTaskDto> rows = await _remoteDataSource.list();
      return Right([for (final DeliveryTaskDto row in rows) row.toEntity()]);
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر إكمال الطلب'));
    } on TypeError {
      return const Left(ServerFailure('تعذر إكمال الطلب'));
    }
  }
}
