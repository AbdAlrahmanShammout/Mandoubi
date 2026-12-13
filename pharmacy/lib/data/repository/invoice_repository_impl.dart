import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/invoice_remote_data_source.dart';
import 'package:pharmacy/data/local/working_invoice_store.dart';
import 'package:pharmacy/data/network/dio_failure_mapper.dart';
import 'package:pharmacy/data/network/submit_failure.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';

/// Saves the working invoice on the device and submits it as one order.
@LazySingleton(as: InvoiceRepository)
class InvoiceRepositoryImpl implements InvoiceRepository {
  InvoiceRepositoryImpl(this._store, this._remote);

  final WorkingInvoiceStore _store;
  final InvoiceRemoteDataSource _remote;

  @override
  Future<Either<Failure, WorkingInvoice>> read(int pharmacyId) async {
    return Right(_store.read(pharmacyId));
  }

  @override
  Future<Either<Failure, WorkingInvoice>> save(
    int pharmacyId,
    WorkingInvoice invoice,
  ) async {
    final bool saved = await _store.write(pharmacyId, invoice);
    if (!saved) {
      return const Left(ServerFailure('تعذر حفظ الفاتورة على الجهاز'));
    }
    return Right(invoice);
  }

  @override
  Future<Either<Failure, SubmittedOrder>> submit(WorkingInvoice invoice) async {
    try {
      final order = await _remote.submit(invoice);
      return Right(order.toEntity());
    } on DioException catch (error) {
      return Left(mapSubmitFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة الطلب'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة الطلب'));
    }
  }

  @override
  Future<Either<Failure, OrderMinimum>> readMinimum() async {
    try {
      final minimum = await _remote.readMinimum();
      return Right(minimum.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة حد الطلب'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة حد الطلب'));
    }
  }
}
