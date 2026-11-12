import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Loads the unsent invoice kept on this device for one pharmacy.
@lazySingleton
class LoadWorkingInvoiceUseCase {
  LoadWorkingInvoiceUseCase(this._repository);

  final InvoiceRepository _repository;

  Future<Either<Failure, WorkingInvoice>> call(int pharmacyId) {
    return _repository.read(pharmacyId);
  }
}
