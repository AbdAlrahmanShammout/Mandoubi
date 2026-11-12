import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/presentation/core/app/pharmacy_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const String environment = String.fromEnvironment(
    'ENV',
    defaultValue: Environment.prod,
  );
  await configureInjection(environment);
  runApp(const PharmacyApp());
}
