import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Submitted orders and the server ranking of requested products.
abstract class OrderRepository {
  /// Orders for the signed-in pharmacy. The use case shows the newest first.
  Future<Either<Failure, List<PharmacyOrder>>> listOrders();

  /// One own order, including its category invoices and snapshotted lines.
  Future<Either<Failure, PharmacyOrder>> readOrder(int id);

  /// The server page of products this pharmacy requested most. Do not sort it again.
  Future<Either<Failure, MostRequestedPage>> listMostRequested({
    required int limit,
    required int offset,
  });
}
