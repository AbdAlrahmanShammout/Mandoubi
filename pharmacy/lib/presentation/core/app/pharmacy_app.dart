import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/presentation/core/app/app_routes.dart';
import 'package:pharmacy/presentation/core/app/app_shell.dart';

/// Root widget. Arabic, right to left, on the phone theme.
class PharmacyApp extends StatelessWidget {
  const PharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مندوبي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      routes: {AppRoutes.shell: (BuildContext context) => const AppShell()},
      initialRoute: AppRoutes.shell,
    );
  }
}
