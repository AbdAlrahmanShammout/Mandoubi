import 'package:dartz/dartz.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/failure/failure.dart';

/// Open deliveries for the signed-in driver.
abstract class TaskRepository {
  /// Assignments still waiting for a result, oldest id first.
  Future<Either<Failure, List<DeliveryTask>>> listAssigned();
}
