import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/auth_repository.dart';
import 'package:pharmacy/domain/usecase/auth/read_current_pharmacy_use_case.dart';
import 'package:pharmacy/domain/usecase/auth/sign_in_use_case.dart';
import 'package:pharmacy/domain/usecase/auth/sign_out_use_case.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_event.dart';
import 'package:pharmacy/presentation/features/auth/pages/sign_in_page.dart';

void main() {
  testWidgets(
    'sign-in headline stays on the phone scale and shows a field error',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final AuthBloc bloc = AuthBloc(
        SignInUseCase(_QuietAuthRepository()),
        SignOutUseCase(_QuietAuthRepository()),
        ReadCurrentPharmacyUseCase(_QuietAuthRepository()),
        SessionSignals(),
      )..add(const SessionChecked());
      addTearDown(bloc.close);
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: SignInPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Text headline = tester.widget<Text>(
        find.byKey(const Key('sign-in-headline')),
      );
      expect(headline.style?.fontSize, AppTypeScale.signInHeadline);
      await tester.enterText(find.byType(TextField).at(0), '123');
      await tester.enterText(find.byType(TextField).at(1), '12345678');
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      expect(find.text('رقم الموبايل غير مكتمل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a revoked session opens sign-in with a clear notice', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final SessionSignals signals = SessionSignals();
    final AuthBloc bloc = AuthBloc(
      SignInUseCase(_QuietAuthRepository()),
      SignOutUseCase(_QuietAuthRepository()),
      ReadCurrentPharmacyUseCase(_QuietAuthRepository()),
      signals,
    )..add(const SessionChecked());
    addTearDown(bloc.close);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: SignInPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    signals.revoke();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-ended')), findsOneWidget);
    expect(find.text('انتهت الجلسة'), findsOneWidget);
    expect(find.text('سجّل الدخول من جديد للمتابعة.'), findsOneWidget);
    expect(find.byKey(const Key('sign-in-headline')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _QuietAuthRepository implements AuthRepository {
  @override
  bool hasSession() => false;

  @override
  Future<Either<Failure, PharmacyProfile>> readCurrentPharmacy() async {
    return const Left(UnauthenticatedFailure(''));
  }

  @override
  Future<Either<Failure, PharmacyProfile>> signIn({
    required String mobileNumber,
    required String password,
  }) async {
    return const Left(
      UnauthenticatedFailure('رقم الموبايل أو كلمة المرور غير صحيحة'),
    );
  }

  @override
  Future<Either<Failure, void>> signOut() async => const Right(null);
}
