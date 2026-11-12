import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Posts the working invoice as one order, then clears it on success.
@lazySingleton
class SubmitInvoiceUseCase {
  SubmitInvoiceUseCase(this._repository);

  final InvoiceRepository _repository;

  Future<Either<Failure, SubmittedOrder>> call({
    required int pharmacyId,
    required WorkingInvoice invoice,
  }) async {
    if (invoice.isEmpty) {
      return const Left(ValidationFailure('لا توجد منتجات في الفاتورة'));
    }
    final Either<Failure, SubmittedOrder> posted = await _repository.submit(
      invoice,
    );
    return posted.fold((Failure failure) => Future.value(Left(failure)), (
      SubmittedOrder order,
    ) async {
      await _repository.save(pharmacyId, const WorkingInvoice.empty());
      return Right(order);
    });
  }
}
