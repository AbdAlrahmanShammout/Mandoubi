import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/core/di/injection.dart';
import 'package:delivery/presentation/core/app/delivery_app.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const String environment = String.fromEnvironment(
    'ENV',
    defaultValue: Environment.prod,
  );
  await configureInjection(environment);
  final AuthBloc authBloc = getIt<AuthBloc>()..add(const SessionChecked());
  runApp(DeliveryApp(authBloc: authBloc));
}
