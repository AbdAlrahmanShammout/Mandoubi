import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';

/// Reads one own order. Another pharmacy's id is a failure from the server.
@lazySingleton
class ReadOrderUseCase {
  ReadOrderUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, PharmacyOrder>> call(int id) {
    return _repository.readOrder(id);
  }
}
