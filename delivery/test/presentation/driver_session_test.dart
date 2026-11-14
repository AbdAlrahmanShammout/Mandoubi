import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/session/session_signals.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';
import 'package:delivery/domain/repositories/task_repository.dart';
import 'package:delivery/domain/usecase/auth/read_current_driver_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_in_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_out_use_case.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/core/app/delivery_app.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';

void main() {
  testWidgets('a driver signs in, sees the account, then leaves the device', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _MemoryAuth auth = _MemoryAuth();
    final AuthBloc bloc = AuthBloc(
      SignInUseCase(auth),
      SignOutUseCase(auth),
      ReadCurrentDriverUseCase(auth),
      SessionSignals(),
    )..add(const SessionChecked());
    final TasksBloc tasks = TasksBloc(ListAssignedTasksUseCase(_EmptyTasks()))
      ..add(const TasksStarted());
    addTearDown(bloc.close);
    addTearDown(tasks.close);
    await tester.pumpWidget(DeliveryApp(authBloc: bloc, tasksBloc: tasks));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '+963911000222');
    await tester.enterText(find.byType(TextField).at(1), 'secret12');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(auth.signInCount, 1);
    expect(auth.hasSession(), isTrue);
    expect(find.text('لا توجد مهام تسليم'), findsOneWidget);
    await tester.tap(find.text('الحساب'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-mobile')), findsOneWidget);
    expect(find.text('الحالة نشط'), findsOneWidget);
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(auth.hasSession(), isFalse);
    expect(find.byKey(const Key('sign-in-headline')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

const DriverProfile _driver = DriverProfile(
  id: 8,
  role: 'DRIVER',
  mobileNumber: '+963911000222',
  status: 'ACTIVE',
);

class _MemoryAuth implements AuthRepository {
  int signInCount = 0;
  String? token;

  @override
  bool hasSession() => token != null;

  @override
  Future<Either<Failure, DriverProfile>> readCurrentDriver() async {
    if (!hasSession()) {
      return const Left(UnauthenticatedFailure(''));
    }
    return const Right(_driver);
  }

  @override
  Future<Either<Failure, DriverProfile>> signIn({
    required String mobileNumber,
    required String password,
  }) async {
    signInCount += 1;
    if (mobileNumber != _driver.mobileNumber || password != 'secret12') {
      return const Left(
        UnauthenticatedFailure('رقم الموبايل أو كلمة المرور غير صحيحة'),
      );
    }
    token = 'driver-token';
    return const Right(_driver);
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    token = null;
    return const Right(null);
  }
}

class _EmptyTasks implements TaskRepository {
  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    return const Right([]);
  }
}
