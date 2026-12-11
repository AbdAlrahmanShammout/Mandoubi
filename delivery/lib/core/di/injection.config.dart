// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:delivery/core/di/register_module.dart' as _i207;
import 'package:delivery/core/session/session_signals.dart' as _i358;
import 'package:delivery/core/storage/token_storage.dart' as _i466;
import 'package:delivery/data/datasource/remote/auth_api_client.dart' as _i568;
import 'package:delivery/data/datasource/remote/auth_remote_data_source.dart'
    as _i181;
import 'package:delivery/data/datasource/remote/delivery_api_client.dart'
    as _i670;
import 'package:delivery/data/datasource/remote/delivery_remote_data_source.dart'
    as _i643;
import 'package:delivery/data/datasource/remote/holding_remote_data_source.dart'
    as _i516;
import 'package:delivery/data/datasource/remote/notification_remote_data_source.dart'
    as _i889;
import 'package:delivery/data/datasource/remote/task_api_client.dart' as _i493;
import 'package:delivery/data/datasource/remote/task_remote_data_source.dart'
    as _i4;
import 'package:delivery/data/repository/auth_repository_impl.dart' as _i10;
import 'package:delivery/data/repository/delivery_repository_impl.dart'
    as _i611;
import 'package:delivery/data/repository/holding_repository_impl.dart' as _i301;
import 'package:delivery/data/repository/notification_repository_impl.dart'
    as _i796;
import 'package:delivery/data/repository/task_repository_impl.dart' as _i953;
import 'package:delivery/domain/repositories/auth_repository.dart' as _i909;
import 'package:delivery/domain/repositories/delivery_repository.dart' as _i817;
import 'package:delivery/domain/repositories/holding_repository.dart' as _i481;
import 'package:delivery/domain/repositories/notification_repository.dart'
    as _i334;
import 'package:delivery/domain/repositories/task_repository.dart' as _i1003;
import 'package:delivery/domain/usecase/auth/read_current_driver_use_case.dart'
    as _i306;
import 'package:delivery/domain/usecase/auth/sign_in_use_case.dart' as _i973;
import 'package:delivery/domain/usecase/auth/sign_out_use_case.dart' as _i780;
import 'package:delivery/domain/usecase/delivery/record_delivery_use_case.dart'
    as _i377;
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart'
    as _i309;
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart'
    as _i954;
import 'package:delivery/presentation/features/delivery/bloc/delivery_bloc.dart'
    as _i638;
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart'
    as _i232;
import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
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
    gh.lazySingleton<_i358.SessionSignals>(() => _i358.SessionSignals());
    gh.lazySingleton<_i466.TokenStorage>(
      () => _i466.TokenStorage(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dio(
        gh<_i466.TokenStorage>(),
        gh<_i358.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i568.AuthApiClient>(
      () => registerModule.authApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i493.TaskApiClient>(
      () => registerModule.taskApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i670.DeliveryApiClient>(
      () => registerModule.deliveryApiClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i516.HoldingRemoteDataSource>(
      () => _i516.HoldingRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i889.NotificationRemoteDataSource>(
      () => _i889.NotificationRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i481.HoldingRepository>(
      () => _i301.HoldingRepositoryImpl(gh<_i516.HoldingRemoteDataSource>()),
    );
    gh.lazySingleton<_i181.AuthRemoteDataSource>(
      () => _i181.AuthRemoteDataSource(gh<_i568.AuthApiClient>()),
    );
    gh.lazySingleton<_i4.TaskRemoteDataSource>(
      () => _i4.TaskRemoteDataSource(gh<_i493.TaskApiClient>()),
    );
    gh.lazySingleton<_i334.NotificationRepository>(
      () => _i796.NotificationRepositoryImpl(
        gh<_i889.NotificationRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i909.AuthRepository>(
      () => _i10.AuthRepositoryImpl(
        gh<_i181.AuthRemoteDataSource>(),
        gh<_i466.TokenStorage>(),
      ),
    );
    gh.lazySingleton<_i306.ReadCurrentDriverUseCase>(
      () => _i306.ReadCurrentDriverUseCase(gh<_i909.AuthRepository>()),
    );
    gh.lazySingleton<_i973.SignInUseCase>(
      () => _i973.SignInUseCase(gh<_i909.AuthRepository>()),
    );
    gh.lazySingleton<_i780.SignOutUseCase>(
      () => _i780.SignOutUseCase(gh<_i909.AuthRepository>()),
    );
    gh.lazySingleton<_i954.AuthBloc>(
      () => _i954.AuthBloc(
        gh<_i973.SignInUseCase>(),
        gh<_i780.SignOutUseCase>(),
        gh<_i306.ReadCurrentDriverUseCase>(),
        gh<_i358.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i643.DeliveryRemoteDataSource>(
      () => _i643.DeliveryRemoteDataSource(gh<_i670.DeliveryApiClient>()),
    );
    gh.lazySingleton<_i1003.TaskRepository>(
      () => _i953.TaskRepositoryImpl(gh<_i4.TaskRemoteDataSource>()),
    );
    gh.lazySingleton<_i817.DeliveryRepository>(
      () => _i611.DeliveryRepositoryImpl(gh<_i643.DeliveryRemoteDataSource>()),
    );
    gh.lazySingleton<_i309.ListAssignedTasksUseCase>(
      () => _i309.ListAssignedTasksUseCase(gh<_i1003.TaskRepository>()),
    );
    gh.factory<_i232.TasksBloc>(
      () => _i232.TasksBloc(gh<_i309.ListAssignedTasksUseCase>()),
    );
    gh.lazySingleton<_i377.RecordDeliveryUseCase>(
      () => _i377.RecordDeliveryUseCase(gh<_i817.DeliveryRepository>()),
    );
    gh.factory<_i638.DeliveryBloc>(
      () => _i638.DeliveryBloc(gh<_i377.RecordDeliveryUseCase>()),
    );
    return this;
  }
}

class _$RegisterModule extends _i207.RegisterModule {}
