// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:pharmacy/core/di/register_module.dart' as _i840;
import 'package:pharmacy/core/session/session_signals.dart' as _i515;
import 'package:pharmacy/core/storage/token_storage.dart' as _i1038;
import 'package:pharmacy/data/datasource/remote/auth_api_client.dart' as _i527;
import 'package:pharmacy/data/datasource/remote/auth_remote_data_source.dart'
    as _i44;
import 'package:pharmacy/data/datasource/remote/catalog_api_client.dart'
    as _i84;
import 'package:pharmacy/data/datasource/remote/catalog_remote_data_source.dart'
    as _i958;
import 'package:pharmacy/data/datasource/remote/invoice_api_client.dart'
    as _i945;
import 'package:pharmacy/data/datasource/remote/invoice_remote_data_source.dart'
    as _i665;
import 'package:pharmacy/data/datasource/remote/notification_remote_data_source.dart'
    as _i828;
import 'package:pharmacy/data/datasource/remote/order_api_client.dart' as _i274;
import 'package:pharmacy/data/datasource/remote/order_remote_data_source.dart'
    as _i368;
import 'package:pharmacy/data/datasource/remote/registration_remote_data_source.dart'
    as _i923;
import 'package:pharmacy/data/local/working_invoice_store.dart' as _i1045;
import 'package:pharmacy/data/repository/auth_repository_impl.dart' as _i219;
import 'package:pharmacy/data/repository/catalog_repository_impl.dart' as _i585;
import 'package:pharmacy/data/repository/invoice_repository_impl.dart' as _i781;
import 'package:pharmacy/data/repository/notification_repository_impl.dart'
    as _i498;
import 'package:pharmacy/data/repository/order_repository_impl.dart' as _i189;
import 'package:pharmacy/data/repository/registration_repository_impl.dart'
    as _i840;
import 'package:pharmacy/domain/repositories/auth_repository.dart' as _i763;
import 'package:pharmacy/domain/repositories/catalog_repository.dart' as _i133;
import 'package:pharmacy/domain/repositories/invoice_repository.dart' as _i2;
import 'package:pharmacy/domain/repositories/notification_repository.dart'
    as _i773;
import 'package:pharmacy/domain/repositories/order_repository.dart' as _i568;
import 'package:pharmacy/domain/repositories/registration_repository.dart'
    as _i172;
import 'package:pharmacy/domain/usecase/auth/read_current_pharmacy_use_case.dart'
    as _i439;
import 'package:pharmacy/domain/usecase/auth/sign_in_use_case.dart' as _i597;
import 'package:pharmacy/domain/usecase/auth/sign_out_use_case.dart' as _i141;
import 'package:pharmacy/domain/usecase/catalog/read_catalog_product_use_case.dart'
    as _i382;
import 'package:pharmacy/domain/usecase/catalog/search_catalog_use_case.dart'
    as _i462;
import 'package:pharmacy/domain/usecase/invoice/add_invoice_line_use_case.dart'
    as _i514;
import 'package:pharmacy/domain/usecase/invoice/change_paid_quantity_use_case.dart'
    as _i544;
import 'package:pharmacy/domain/usecase/invoice/load_order_minimum_use_case.dart'
    as _i991;
import 'package:pharmacy/domain/usecase/invoice/load_working_invoice_use_case.dart'
    as _i874;
import 'package:pharmacy/domain/usecase/invoice/remove_invoice_line_use_case.dart'
    as _i812;
import 'package:pharmacy/domain/usecase/invoice/submit_invoice_use_case.dart'
    as _i990;
import 'package:pharmacy/domain/usecase/orders/list_most_requested_use_case.dart'
    as _i817;
import 'package:pharmacy/domain/usecase/orders/list_orders_use_case.dart'
    as _i753;
import 'package:pharmacy/domain/usecase/orders/read_order_use_case.dart'
    as _i733;
import 'package:pharmacy/domain/usecase/registration/load_areas_use_case.dart'
    as _i1038;
import 'package:pharmacy/domain/usecase/registration/load_governorates_use_case.dart'
    as _i1003;
import 'package:pharmacy/domain/usecase/registration/register_pharmacy_use_case.dart'
    as _i957;
import 'package:pharmacy/presentation/features/auth/bloc/auth_bloc.dart'
    as _i912;
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_bloc.dart'
    as _i217;
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart'
    as _i386;
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_bloc.dart'
    as _i1061;
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart'
    as _i425;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.preferences,
      preResolve: true,
    );
    gh.lazySingleton<_i515.SessionSignals>(() => _i515.SessionSignals());
    gh.lazySingleton<_i1038.TokenStorage>(
      () => _i1038.TokenStorage(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i1045.WorkingInvoiceStore>(
      () => _i1045.WorkingInvoiceStore(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dio(
        gh<_i1038.TokenStorage>(),
        gh<_i515.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i828.NotificationRemoteDataSource>(
      () => _i828.NotificationRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i923.RegistrationRemoteDataSource>(
      () => _i923.RegistrationRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i773.NotificationRepository>(
      () => _i498.NotificationRepositoryImpl(
        gh<_i828.NotificationRemoteDataSource>(),
      ),
    );
    gh.factory<_i1061.NotificationsBloc>(
      () => _i1061.NotificationsBloc(gh<_i773.NotificationRepository>()),
    );
    gh.lazySingleton<_i172.RegistrationRepository>(
      () => _i840.RegistrationRepositoryImpl(
        gh<_i923.RegistrationRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i527.AuthApiClient>(
      () => registerModule.authApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i84.CatalogApiClient>(
      () => registerModule.catalogApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i945.InvoiceApiClient>(
      () => registerModule.invoiceApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i274.OrderApiClient>(
      () => registerModule.orderApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i368.OrderRemoteDataSource>(
      () => _i368.OrderRemoteDataSource(
        gh<_i274.OrderApiClient>(),
        gh<_i84.CatalogApiClient>(),
      ),
    );
    gh.lazySingleton<_i1038.LoadAreasUseCase>(
      () => _i1038.LoadAreasUseCase(gh<_i172.RegistrationRepository>()),
    );
    gh.lazySingleton<_i1003.LoadGovernoratesUseCase>(
      () => _i1003.LoadGovernoratesUseCase(gh<_i172.RegistrationRepository>()),
    );
    gh.lazySingleton<_i957.RegisterPharmacyUseCase>(
      () => _i957.RegisterPharmacyUseCase(gh<_i172.RegistrationRepository>()),
    );
    gh.lazySingleton<_i665.InvoiceRemoteDataSource>(
      () => _i665.InvoiceRemoteDataSource(gh<_i945.InvoiceApiClient>()),
    );
    gh.lazySingleton<_i2.InvoiceRepository>(
      () => _i781.InvoiceRepositoryImpl(
        gh<_i1045.WorkingInvoiceStore>(),
        gh<_i665.InvoiceRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i514.AddInvoiceLineUseCase>(
      () => _i514.AddInvoiceLineUseCase(gh<_i2.InvoiceRepository>()),
    );
    gh.lazySingleton<_i544.ChangePaidQuantityUseCase>(
      () => _i544.ChangePaidQuantityUseCase(gh<_i2.InvoiceRepository>()),
    );
    gh.lazySingleton<_i991.LoadOrderMinimumUseCase>(
      () => _i991.LoadOrderMinimumUseCase(gh<_i2.InvoiceRepository>()),
    );
    gh.lazySingleton<_i874.LoadWorkingInvoiceUseCase>(
      () => _i874.LoadWorkingInvoiceUseCase(gh<_i2.InvoiceRepository>()),
    );
    gh.lazySingleton<_i812.RemoveInvoiceLineUseCase>(
      () => _i812.RemoveInvoiceLineUseCase(gh<_i2.InvoiceRepository>()),
    );
    gh.lazySingleton<_i990.SubmitInvoiceUseCase>(
      () => _i990.SubmitInvoiceUseCase(gh<_i2.InvoiceRepository>()),
    );
    gh.factory<_i386.InvoiceBloc>(
      () => _i386.InvoiceBloc(
        gh<_i874.LoadWorkingInvoiceUseCase>(),
        gh<_i514.AddInvoiceLineUseCase>(),
        gh<_i544.ChangePaidQuantityUseCase>(),
        gh<_i812.RemoveInvoiceLineUseCase>(),
        gh<_i990.SubmitInvoiceUseCase>(),
        gh<_i991.LoadOrderMinimumUseCase>(),
      ),
    );
    gh.lazySingleton<_i958.CatalogRemoteDataSource>(
      () => _i958.CatalogRemoteDataSource(gh<_i84.CatalogApiClient>()),
    );
    gh.lazySingleton<_i568.OrderRepository>(
      () => _i189.OrderRepositoryImpl(gh<_i368.OrderRemoteDataSource>()),
    );
    gh.lazySingleton<_i44.AuthRemoteDataSource>(
      () => _i44.AuthRemoteDataSource(gh<_i527.AuthApiClient>()),
    );
    gh.lazySingleton<_i133.CatalogRepository>(
      () => _i585.CatalogRepositoryImpl(gh<_i958.CatalogRemoteDataSource>()),
    );
    gh.lazySingleton<_i817.ListMostRequestedUseCase>(
      () => _i817.ListMostRequestedUseCase(gh<_i568.OrderRepository>()),
    );
    gh.lazySingleton<_i753.ListOrdersUseCase>(
      () => _i753.ListOrdersUseCase(gh<_i568.OrderRepository>()),
    );
    gh.lazySingleton<_i733.ReadOrderUseCase>(
      () => _i733.ReadOrderUseCase(gh<_i568.OrderRepository>()),
    );
    gh.lazySingleton<_i763.AuthRepository>(
      () => _i219.AuthRepositoryImpl(
        gh<_i44.AuthRemoteDataSource>(),
        gh<_i1038.TokenStorage>(),
      ),
    );
    gh.lazySingleton<_i382.ReadCatalogProductUseCase>(
      () => _i382.ReadCatalogProductUseCase(gh<_i133.CatalogRepository>()),
    );
    gh.lazySingleton<_i462.SearchCatalogUseCase>(
      () => _i462.SearchCatalogUseCase(gh<_i133.CatalogRepository>()),
    );
    gh.factory<_i217.CatalogBloc>(
      () => _i217.CatalogBloc(
        gh<_i462.SearchCatalogUseCase>(),
        gh<_i382.ReadCatalogProductUseCase>(),
      ),
    );
    gh.factory<_i425.OrdersBloc>(
      () => _i425.OrdersBloc(
        gh<_i753.ListOrdersUseCase>(),
        gh<_i733.ReadOrderUseCase>(),
        gh<_i817.ListMostRequestedUseCase>(),
      ),
    );
    gh.lazySingleton<_i439.ReadCurrentPharmacyUseCase>(
      () => _i439.ReadCurrentPharmacyUseCase(gh<_i763.AuthRepository>()),
    );
    gh.lazySingleton<_i597.SignInUseCase>(
      () => _i597.SignInUseCase(gh<_i763.AuthRepository>()),
    );
    gh.lazySingleton<_i141.SignOutUseCase>(
      () => _i141.SignOutUseCase(gh<_i763.AuthRepository>()),
    );
    gh.lazySingleton<_i912.AuthBloc>(
      () => _i912.AuthBloc(
        gh<_i597.SignInUseCase>(),
        gh<_i141.SignOutUseCase>(),
        gh<_i439.ReadCurrentPharmacyUseCase>(),
        gh<_i515.SessionSignals>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i840.RegisterModule {}
