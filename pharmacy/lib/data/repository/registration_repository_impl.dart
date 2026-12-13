import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/registration_remote_data_source.dart';
import 'package:pharmacy/domain/entities/location/area.dart';
import 'package:pharmacy/domain/entities/location/governorate.dart';
import 'package:pharmacy/domain/entities/registration/pharmacy_registration.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/registration_repository.dart';

/// Registration calls. The pharmacy is not signed in yet.
@LazySingleton(as: RegistrationRepository)
class RegistrationRepositoryImpl implements RegistrationRepository {
  RegistrationRepositoryImpl(this._remoteDataSource);

  final RegistrationRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, List<Governorate>>> listGovernorates() async {
    try {
      final List<Map<String, dynamic>> rows = await _remoteDataSource
          .listGovernorates();
      return Right(
        rows
            .map(
              (Map<String, dynamic> row) => Governorate(
                id: row['id'] as int,
                name: row['name'] as String,
              ),
            )
            .toList(),
      );
    } on DioException catch (error) {
      return Left(_map(error));
    }
  }

  @override
  Future<Either<Failure, List<Area>>> listAreas(int governorateId) async {
    try {
      final List<Map<String, dynamic>> rows = await _remoteDataSource
          .listAreas(governorateId);
      return Right(
        rows
            .map(
              (Map<String, dynamic> row) => Area(
                id: row['id'] as int,
                name: row['name'] as String,
                governorateId: row['governorateId'] as int,
              ),
            )
            .toList(),
      );
    } on DioException catch (error) {
      return Left(_map(error));
    }
  }

  @override
  Future<Either<Failure, void>> register(PharmacyRegistration input) async {
    try {
      await _remoteDataSource.register(input);
      return const Right(null);
    } on DioException catch (error) {
      return Left(_map(error));
    }
  }

  Failure _map(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return const ServerFailure('تعذر الاتصال بالخادم');
    }
    if (error.response?.statusCode == 409) {
      return const ServerFailure('رقم الموبايل مستخدم لحساب آخر');
    }
    return const ServerFailure('تعذر إرسال طلب الحساب');
  }
}
