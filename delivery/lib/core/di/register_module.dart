import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/core/network/dio_factory.dart';
import 'package:delivery/core/session/session_signals.dart';
import 'package:delivery/core/storage/token_storage.dart';
import 'package:delivery/data/datasource/remote/auth_api_client.dart';
import 'package:delivery/data/datasource/remote/delivery_api_client.dart';
import 'package:delivery/data/datasource/remote/task_api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Third-party objects that injectable cannot construct on its own.
@module
abstract class RegisterModule {
  @preResolve
  Future<SharedPreferences> get preferences => SharedPreferences.getInstance();

  @lazySingleton
  Dio dio(TokenStorage tokenStorage, SessionSignals sessionSignals) {
    return DioFactory.create(tokenStorage, sessionSignals);
  }

  @lazySingleton
  AuthApiClient authApiClient(Dio dio) => AuthApiClient(dio);

  @lazySingleton
  TaskApiClient taskApiClient(Dio dio) => TaskApiClient(dio);

  @lazySingleton
  DeliveryApiClient deliveryApiClient(Dio dio) => DeliveryApiClient(dio);
}
