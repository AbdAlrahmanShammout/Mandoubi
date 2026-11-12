import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Sets the paid quantity and stops it at the product minimum and maximum.
@lazySingleton
class ChangePaidQuantityUseCase {
  ChangePaidQuantityUseCase(this._repository);

  final InvoiceRepository _repository;

  Future<Either<Failure, WorkingInvoice>> call({
    required int pharmacyId,
    required WorkingInvoice invoice,
    required int productId,
    required int paidQuantity,
  }) {
    final Either<Failure, WorkingInvoice> next = invoice.changePaidQuantity(
      productId: productId,
      paidQuantity: paidQuantity,
    );
    return next.fold(
      (Failure failure) => Future.value(Left(failure)),
      (WorkingInvoice updated) => _repository.save(pharmacyId, updated),
    );
  }
}
