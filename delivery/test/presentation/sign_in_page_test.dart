import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/session/session_signals.dart';
import 'package:delivery/core/theme/app_theme.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';
import 'package:delivery/domain/usecase/auth/read_current_driver_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_in_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_out_use_case.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/auth/pages/sign_in_page.dart';

void main() {
  testWidgets(
    'sign-in headline stays on the phone scale and shows a field error',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final AuthBloc bloc = AuthBloc(
        SignInUseCase(_QuietAuthRepository()),
        SignOutUseCase(_QuietAuthRepository()),
        ReadCurrentDriverUseCase(_QuietAuthRepository()),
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
      expect(headline.style?.fontSize, lessThan(38));
      await tester.enterText(find.byType(TextField).at(0), '123');
      await tester.enterText(find.byType(TextField).at(1), '12345678');
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      expect(find.text('رقم الموبايل غير مكتمل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _QuietAuthRepository implements AuthRepository {
  @override
  bool hasSession() => false;

  @override
  Future<Either<Failure, DriverProfile>> readCurrentDriver() async {
    return const Left(UnauthenticatedFailure(''));
  }

  @override
  Future<Either<Failure, DriverProfile>> signIn({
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
