import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/order_remote_data_source.dart';
import 'package:pharmacy/data/dto/orders/pharmacy_order_dto.dart';
import 'package:pharmacy/data/network/dio_failure_mapper.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';

/// Loads order history from pharmacy-api. Newest-first ordering happens in the use case.
@LazySingleton(as: OrderRepository)
class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._remote);

  final OrderRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<PharmacyOrder>>> listOrders() async {
    try {
      final orders = await _remote.listOrders();
      return Right([
        for (final PharmacyOrderDto order in orders) order.toEntity(),
      ]);
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة الطلبات'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة الطلبات'));
    }
  }

  @override
  Future<Either<Failure, PharmacyOrder>> readOrder(int id) async {
    try {
      final order = await _remote.readOrder(id);
      return Right(order.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة الطلب'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة الطلب'));
    }
  }

  @override
  Future<Either<Failure, MostRequestedPage>> listMostRequested({
    required int limit,
    required int offset,
  }) async {
    try {
      final page = await _remote.listMostRequested(
        limit: limit,
        offset: offset,
      );
      return Right(page.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة المنتجات'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة المنتجات'));
    }
  }
}
