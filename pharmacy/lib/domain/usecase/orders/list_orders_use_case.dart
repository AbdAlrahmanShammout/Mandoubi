import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';

/// Loads this pharmacy's submitted orders, newest first.
@lazySingleton
class ListOrdersUseCase {
  ListOrdersUseCase(this._repository);

  final OrderRepository _repository;

  /// Returns the pharmacy history with the latest order at the top.
  Future<Either<Failure, List<PharmacyOrder>>> call() async {
    final Either<Failure, List<PharmacyOrder>> result = await _repository.listOrders();
    return result.map(_newestFirst);
  }
}

List<PharmacyOrder> _newestFirst(List<PharmacyOrder> orders) {
  final List<PharmacyOrder> sorted = List<PharmacyOrder>.of(orders);
  sorted.sort((PharmacyOrder left, PharmacyOrder right) {
    final int byDate = right.createdAt.compareTo(left.createdAt);
    if (byDate != 0) {
      return byDate;
    }
    return right.id.compareTo(left.id);
  });
  return sorted;
}
