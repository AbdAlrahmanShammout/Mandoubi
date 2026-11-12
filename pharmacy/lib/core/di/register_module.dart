import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/core/network/dio_factory.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/storage/token_storage.dart';
import 'package:pharmacy/data/datasource/remote/auth_api_client.dart';
import 'package:pharmacy/data/datasource/remote/catalog_api_client.dart';
import 'package:pharmacy/data/datasource/remote/invoice_api_client.dart';
import 'package:pharmacy/data/datasource/remote/order_api_client.dart';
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
  CatalogApiClient catalogApiClient(Dio dio) => CatalogApiClient(dio);

  @lazySingleton
  InvoiceApiClient invoiceApiClient(Dio dio) => InvoiceApiClient(dio);

  @lazySingleton
  OrderApiClient orderApiClient(Dio dio) => OrderApiClient(dio);
}
