import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/holding_remote_data_source.dart';
import 'package:delivery/data/dto/holdings/cash_position_dto.dart';
import 'package:delivery/data/network/dio_failure_mapper.dart';
import 'package:delivery/domain/entities/holdings/cash_position.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/holding_repository.dart';

/// Loads the cash the signed-in driver still holds.
@LazySingleton(as: HoldingRepository)
class HoldingRepositoryImpl implements HoldingRepository {
  HoldingRepositoryImpl(this._remote);

  final HoldingRemoteDataSource _remote;

  @override
  Future<Either<Failure, CashPosition>> readPosition() async {
    try {
      final CashPositionDto position = await _remote.readPosition();
      return Right(position.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة العهدة'));
    } on TypeError {
      return const Left(ServerFailure('تعذر قراءة العهدة'));
    }
  }
}
