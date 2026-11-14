import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/theme/app_theme.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/task_repository.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/core/app/app_shell.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';

void main() {
  test('phone type stays smaller than the admin desktop scale', () {
    expect(AppTypeScale.pageTitle, lessThan(26));
    expect(AppTypeScale.navLabel, lessThan(15));
    expect(AppTypeScale.button, lessThan(16));
    expect(AppTypeScale.wordmark, lessThan(20));
    expect(AppTypeScale.signInHeadline, lessThan(38));
    expect(AppTypeScale.body, greaterThanOrEqualTo(14));
    expect(AppTypeScale.navLabel, greaterThanOrEqualTo(11));
  });

  testWidgets('the driver shell uses the phone scale and no pharmacy tabs', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final TasksBloc tasks = TasksBloc(ListAssignedTasksUseCase(_EmptyTasks()))
      ..add(const TasksStarted());
    addTearDown(tasks.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: BlocProvider<TasksBloc>.value(
            value: tasks,
            child: const AppShell(driver: _driver),
          ),
        ),
      ),
    );
    final Text title = tester.widget<Text>(
      find.byKey(const Key('shell-page-title')),
    );
    expect(title.data, 'المهام');
    expect(title.style?.fontSize, AppTypeScale.pageTitle);
    expect(find.text('الحساب'), findsOneWidget);
    expect(find.text('الفاتورة'), findsNothing);
    expect(find.text('المنتجات'), findsNothing);
    await tester.tap(find.text('الحساب'));
    await tester.pumpAndSettle();
    expect(find.text('0999111222'), findsWidgets);
    expect(find.text('الحالة نشط'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

const DriverProfile _driver = DriverProfile(
  id: 4,
  role: 'DRIVER',
  mobileNumber: '0999111222',
  status: 'ACTIVE',
);

class _EmptyTasks implements TaskRepository {
  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    return const Right([]);
  }
}
