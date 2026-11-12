import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/core/network/dio_factory.dart';
import 'package:pharmacy/core/storage/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Third-party objects that injectable cannot construct on its own.
@module
abstract class RegisterModule {
  @preResolve
  Future<SharedPreferences> get preferences => SharedPreferences.getInstance();

  @lazySingleton
  Dio dio(TokenStorage tokenStorage) => DioFactory.create(tokenStorage);
}
