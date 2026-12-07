import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/notification_remote_data_source.dart';
import 'package:delivery/data/network/dio_failure_mapper.dart';
import 'package:delivery/domain/entities/notifications/notification_page.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/notification_repository.dart';

/// Loads the driver inbox from the API.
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
    });
  }

  @override
  Future<Either<Failure, int>> countUnread() {
    return _guard(_remote.countUnread);
  }

  @override
  Future<Either<Failure, void>> markRead(int id) {
    return _guard(() async {
      await _remote.markRead(id);
    });
  }

  @override
  Future<Either<Failure, int>> markAllRead() {
    return _guard(_remote.markAllRead);
  }

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() load) async {
    try {
      return Right(await load());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة الإشعارات'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة الإشعارات'));
    }
  }
}
