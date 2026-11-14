import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/task_repository.dart';

/// Loads the driver's open assignments in the server order.
@lazySingleton
class ListAssignedTasksUseCase {
  ListAssignedTasksUseCase(this._repository);

  final TaskRepository _repository;

  Future<Either<Failure, List<DeliveryTask>>> call() {
    return _repository.listAssigned();
  }
}
