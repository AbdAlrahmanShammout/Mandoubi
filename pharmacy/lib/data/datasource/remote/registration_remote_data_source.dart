import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/registration/pharmacy_registration.dart';

/// Public pharmacy routes used before sign-in.
@lazySingleton
class RegistrationRemoteDataSource {
  RegistrationRemoteDataSource(this._dio);

  final Dio _dio;

  /// Loads every governorate.
  Future<List<Map<String, dynamic>>> listGovernorates() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/pharmacy/governorates',
    );
    return _rows(response.data);
  }

  /// Loads the areas of one governorate.
  Future<List<Map<String, dynamic>>> listAreas(int governorateId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      '/pharmacy/governorates/$governorateId/areas',
    );
    return _rows(response.data);
  }

  /// Posts a pharmacy application.
  Future<void> register(PharmacyRegistration input) async {
    await _dio.post<dynamic>(
      '/pharmacy/registrations',
      data: <String, dynamic>{
        'name': input.name,
        'licenseHolderName': input.licenseHolderName,
        'governorateId': input.governorateId,
        'areaId': input.areaId,
        'addressDetail': input.addressDetail,
        'mobileNumber': input.mobileNumber,
        'password': input.password,
      },
    );
  }

  List<Map<String, dynamic>> _rows(dynamic data) {
    if (data is! List) {
      return const <Map<String, dynamic>>[];
    }
    return data
        .whereType<Map>()
        .map((Map<dynamic, dynamic> row) => Map<String, dynamic>.from(row))
        .toList();
  }
}
