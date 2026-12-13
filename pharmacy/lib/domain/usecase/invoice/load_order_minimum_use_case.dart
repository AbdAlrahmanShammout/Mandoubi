import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Loads the floors a pharmacy order must exceed.
@lazySingleton
class LoadOrderMinimumUseCase {
  LoadOrderMinimumUseCase(this._repository);

  final InvoiceRepository _repository;

  Future<Either<Failure, OrderMinimum>> call() {
    return _repository.readMinimum();
  }
}
