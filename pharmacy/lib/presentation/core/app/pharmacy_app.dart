import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';
import 'package:pharmacy/presentation/core/app/app_shell.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_bloc.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_event.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_state.dart';
import 'package:pharmacy/presentation/features/auth/pages/sign_in_page.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_state.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';

/// Root widget. Arabic, right to left, on the phone theme.
class PharmacyApp extends StatelessWidget {
  const PharmacyApp({required this.authBloc, super.key});

  final AuthBloc authBloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp(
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
        home: const _SessionGate(),
      ),
    );
  }
}

class _SessionGate extends StatelessWidget {
  const _SessionGate();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (AuthState previous, AuthState current) {
        final bool wasSignedIn =
            previous is Authenticated ||
            (previous is AuthSubmitting && previous.pharmacy != null);
        return wasSignedIn && current is Unauthenticated;
      },
      listener: (BuildContext context, AuthState state) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).popUntil((Route<dynamic> route) => route.isFirst);
      },
      child: const _SessionHost(),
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
        if (state is Authenticated ||
            (state is AuthSubmitting && state.pharmacy != null)) {
          final pharmacy = state is Authenticated
              ? state.pharmacy
              : (state as AuthSubmitting).pharmacy!;
          return MultiBlocProvider(
            providers: [
              BlocProvider<CatalogBloc>(create: (_) => getIt<CatalogBloc>()),
              BlocProvider<InvoiceBloc>(
                create: (_) =>
                    getIt<InvoiceBloc>()..add(InvoiceStarted(pharmacy.id)),
              ),
              BlocProvider<OrdersBloc>(
                create: (_) => getIt<OrdersBloc>()..add(const OrdersStarted()),
              ),
            ],
            child: _SignedInShell(
              pharmacy: pharmacy,
              onSignOut: state is AuthSubmitting
                  ? null
                  : () =>
                        context.read<AuthBloc>().add(const SignOutRequested()),
            ),
          );
        }
        return const SignInPage();
      },
    );
  }
}

class _SignedInShell extends StatelessWidget {
  const _SignedInShell({required this.pharmacy, required this.onSignOut});

  final PharmacyProfile pharmacy;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final int lineCount = context.select<InvoiceBloc, int>(
      (InvoiceBloc bloc) => bloc.state.lineCount,
    );
    return BlocListener<InvoiceBloc, InvoiceState>(
      listenWhen: (InvoiceState previous, InvoiceState current) {
        return current.notice != null && current.notice != previous.notice;
      },
      listener: (BuildContext context, InvoiceState state) {
        final String? notice = state.notice;
        if (notice == null) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(notice)));
        context.read<InvoiceBloc>().add(const InvoiceNoticeConsumed());
      },
      child: AppShell(
        pharmacy: pharmacy,
        onSignOut: onSignOut,
        invoiceLineCount: lineCount,
        notifications: getIt.isRegistered<NotificationRepository>()
            ? getIt<NotificationRepository>()
            : null,
      ),
    );
  }
}
