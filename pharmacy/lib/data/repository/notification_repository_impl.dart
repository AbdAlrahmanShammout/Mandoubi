import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/notification_remote_data_source.dart';
import 'package:pharmacy/data/network/dio_failure_mapper.dart';
import 'package:pharmacy/domain/entities/notifications/notification_page.dart';
import 'package:pharmacy/domain/entities/notifications/statement_summary.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';

/// Loads the pharmacy inbox from pharmacy-api.
@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._remote);

  final NotificationRemoteDataSource _remote;

  @override
  Future<Either<Failure, NotificationPage>> list({
    required int limit,
    required int offset,
  }) {
    return _guard(() async {
      final page = await _remote.list(limit: limit, offset: offset);
      return page.toEntity();
    }, 'تعذر قراءة الإشعارات');
  }

  @override
  Future<Either<Failure, int>> countUnread() {
    return _guard(_remote.countUnread, 'تعذر قراءة الإشعارات');
  }

  @override
  Future<Either<Failure, void>> markRead(int id) {
    return _guard(() async {
      await _remote.markRead(id);
    }, 'تعذر تحديث الإشعار');
  }

  @override
  Future<Either<Failure, int>> markAllRead() {
    return _guard(_remote.markAllRead, 'تعذر تحديث الإشعارات');
  }

  @override
  Future<Either<Failure, int>> readInvoiceOrderId(int invoiceId) {
    return _guard(
      () => _remote.readInvoiceOrderId(invoiceId),
      'تعذر فتح الفاتورة',
    );
  }

  @override
  Future<Either<Failure, StatementSummary>> readStatement() {
    return _guard(() async {
      final statement = await _remote.readStatement();
      return statement.toEntity();
    }, 'تعذر قراءة كشف الحساب');
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function() load,
    String message,
  ) async {
    try {
      return Right(await load());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return Left(ServerFailure(message));
    } on TypeError {
      return Left(ServerFailure(message));
    }
  }
}
