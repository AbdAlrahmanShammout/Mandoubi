import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Device invoice plus the one call that creates an order.
abstract class InvoiceRepository {
  /// Reads the unsent invoice for this pharmacy. A missing invoice is empty.
  Future<Either<Failure, WorkingInvoice>> read(int pharmacyId);

  /// Stores the unsent invoice. An empty invoice removes the saved lines.
  Future<Either<Failure, WorkingInvoice>> save(
    int pharmacyId,
    WorkingInvoice invoice,
  );

  /// Posts one order. Does not clear the device invoice.
  Future<Either<Failure, SubmittedOrder>> submit(WorkingInvoice invoice);

  /// Reads the floors an order must exceed. Zero means any positive amount is enough.
  Future<Either<Failure, OrderMinimum>> readMinimum();
}
