import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/notifications/notification_page.dart';
import 'package:pharmacy/domain/entities/notifications/statement_summary.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Pharmacy inbox and the statement a payment notification opens.
abstract class NotificationRepository {
  Future<Either<Failure, NotificationPage>> list({
    required int limit,
    required int offset,
  });

  Future<Either<Failure, int>> countUnread();

  Future<Either<Failure, void>> markRead(int id);

  Future<Either<Failure, int>> markAllRead();

  /// Order that owns the invoice, so the orders tab can open it.
  Future<Either<Failure, int>> readInvoiceOrderId(int invoiceId);

  Future<Either<Failure, StatementSummary>> readStatement();
}
