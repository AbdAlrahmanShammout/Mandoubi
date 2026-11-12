import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';

/// Asks the server for the products this pharmacy requested most.
@lazySingleton
class ListMostRequestedUseCase {
  ListMostRequestedUseCase(this._repository);

  final OrderRepository _repository;
  static const int defaultLimit = 20;
  static const int maximumLimit = 100;

  Future<Either<Failure, MostRequestedPage>> call({
    int limit = defaultLimit,
    int offset = 0,
  }) {
    final int size = limit.clamp(1, maximumLimit);
    final int start = offset < 0 ? 0 : offset;
    return _repository.listMostRequested(limit: size, offset: start);
  }
}
