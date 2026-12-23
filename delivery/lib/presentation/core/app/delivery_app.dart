import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:delivery/core/di/injection.dart';
import 'package:delivery/core/theme/app_theme.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/repositories/holding_repository.dart';
import 'package:delivery/domain/repositories/notification_repository.dart';
import 'package:delivery/presentation/core/app/app_shell.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_state.dart';
import 'package:delivery/presentation/features/auth/pages/sign_in_page.dart';
import 'package:delivery/presentation/features/delivery/delivery_result_route.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';

/// Root widget. Arabic, right to left, on the phone theme.
class DeliveryApp extends StatelessWidget {
  const DeliveryApp({
    required this.authBloc,
    this.tasksBloc,
    this.openResult,
    super.key,
  });

  final AuthBloc authBloc;

  /// Set in tests. The running app builds the bloc from [getIt].
  final TasksBloc? tasksBloc;

  /// Set in tests. The running app opens the result page from [getIt].
  final DeliveryResultOpener? openResult;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp(
        title: 'مندوبي التوصيل',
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
        home: _SessionHost(tasksBloc: tasksBloc, openResult: openResult),
      ),
    );
  }
}

class _SessionHost extends StatelessWidget {
  const _SessionHost({this.tasksBloc, this.openResult});

  final TasksBloc? tasksBloc;
  final DeliveryResultOpener? openResult;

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
          return _SignedInShell(
            driver: driver,
            tasksBloc: tasksBloc,
            openResult: openResult,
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

class _SignedInShell extends StatelessWidget {
  const _SignedInShell({
    required this.driver,
    required this.onSignOut,
    this.tasksBloc,
    this.openResult,
  });

  final DriverProfile driver;
  final VoidCallback? onSignOut;
  final TasksBloc? tasksBloc;
  final DeliveryResultOpener? openResult;

  @override
  Widget build(BuildContext context) {
    final Widget shell = AppShell(
      driver: driver,
      onSignOut: onSignOut,
      openResult: openResult,
      notifications: getIt.isRegistered<NotificationRepository>()
          ? getIt<NotificationRepository>()
          : null,
      holdings: getIt.isRegistered<HoldingRepository>()
          ? getIt<HoldingRepository>()
          : null,
    );
    final TasksBloc? injected = tasksBloc;
    if (injected != null) {
      return BlocProvider<TasksBloc>.value(value: injected, child: shell);
    }
    return BlocProvider<TasksBloc>(
      create: (_) => getIt<TasksBloc>()..add(const TasksStarted()),
      child: shell,
    );
  }
}
