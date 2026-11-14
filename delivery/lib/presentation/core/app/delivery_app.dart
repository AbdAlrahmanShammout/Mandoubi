import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:delivery/core/theme/app_theme.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/presentation/core/app/app_shell.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_state.dart';
import 'package:delivery/presentation/features/auth/pages/sign_in_page.dart';

/// Root widget. Arabic, right to left, on the phone theme.
class DeliveryApp extends StatelessWidget {
  const DeliveryApp({required this.authBloc, super.key});

  final AuthBloc authBloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp(
        title: 'المندوب',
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
        home: const _SessionHost(),
      ),
    );
  }
}

class _SessionHost extends StatelessWidget {
  const _SessionHost();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (BuildContext context, AuthState state) {
        if (state is AuthChecking) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final DriverProfile? driver = _driverOf(state);
        if (driver != null) {
          return AppShell(
            driver: driver,
            onSignOut: state is AuthSubmitting
                ? null
                : () => context.read<AuthBloc>().add(const SignOutRequested()),
          );
        }
        return const SignInPage();
      },
    );
  }

  DriverProfile? _driverOf(AuthState state) {
    if (state is Authenticated) {
      return state.driver;
    }
    if (state is AuthSubmitting) {
      return state.driver;
    }
    return null;
  }
}
