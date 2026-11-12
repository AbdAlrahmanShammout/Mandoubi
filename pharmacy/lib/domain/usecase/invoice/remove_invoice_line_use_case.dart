import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Removes one line from the device invoice.
@lazySingleton
class RemoveInvoiceLineUseCase {
  RemoveInvoiceLineUseCase(this._repository);

  final InvoiceRepository _repository;

  Future<Either<Failure, WorkingInvoice>> call({
    required int pharmacyId,
    required WorkingInvoice invoice,
    required int productId,
  }) {
    return _repository.save(pharmacyId, invoice.removeProduct(productId));
  }
}
