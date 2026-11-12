import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';

/// Loads this pharmacy's submitted orders in the server order.
@lazySingleton
class ListOrdersUseCase {
  ListOrdersUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, List<PharmacyOrder>>> call() {
    return _repository.listOrders();
  }
}
