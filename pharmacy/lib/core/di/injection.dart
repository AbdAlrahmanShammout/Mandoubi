import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/core/di/injection.config.dart';

/// Service locator for the pharmacy app.
final GetIt getIt = GetIt.instance;

/// Registers core and feature dependencies for [environment].
@InjectableInit()
Future<GetIt> configureInjection(String environment) {
  return getIt.init(environment: environment);
}
