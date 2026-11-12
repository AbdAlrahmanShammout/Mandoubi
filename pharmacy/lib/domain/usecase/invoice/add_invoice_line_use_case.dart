import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Adds a product or raises the paid quantity of the line that already has it.
@lazySingleton
class AddInvoiceLineUseCase {
  AddInvoiceLineUseCase(this._repository);

  final InvoiceRepository _repository;

  Future<Either<Failure, WorkingInvoice>> call({
    required int pharmacyId,
    required WorkingInvoice invoice,
    required CatalogProduct product,
  }) {
    return _save(pharmacyId, invoice.addProduct(product));
  }

  Future<Either<Failure, WorkingInvoice>> _save(
    int pharmacyId,
    Either<Failure, WorkingInvoice> next,
  ) {
    return next.fold(
      (Failure failure) => Future.value(Left(failure)),
      (WorkingInvoice invoice) => _repository.save(pharmacyId, invoice),
    );
  }
}
