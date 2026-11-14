import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/delivery_remote_data_source.dart';
import 'package:delivery/data/dto/delivery/record_delivery_request_dto.dart';
import 'package:delivery/data/dto/delivery/recorded_delivery_dto.dart';
import 'package:delivery/data/network/dio_failure_mapper.dart';
import 'package:delivery/domain/entities/delivery/delivery_submission.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/delivery_repository.dart';

/// Posts one result and maps the stored event. It does not send the request again.
@LazySingleton(as: DeliveryRepository)
class DeliveryRepositoryImpl implements DeliveryRepository {
  DeliveryRepositoryImpl(this._remoteDataSource);

  final DeliveryRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, RecordedDelivery>> record(
    DeliverySubmission submission,
  ) async {
    try {
      final RecordedDeliveryDto recorded = await _remoteDataSource.record(
        invoiceId: submission.invoiceId,
        body: RecordDeliveryRequestDto(
          result: submission.result.apiValue,
          recipientName: submission.recipientName,
          nonDeliveryReason: submission.reason?.apiValue,
          note: submission.note,
        ),
      );
      return Right(recorded.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر إكمال الطلب'));
    } on TypeError {
      return const Left(ServerFailure('تعذر إكمال الطلب'));
    }
  }
}
