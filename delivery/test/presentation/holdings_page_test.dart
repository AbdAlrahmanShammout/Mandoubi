import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/theme/app_theme.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/entities/holdings/cash_holding.dart';
import 'package:delivery/domain/entities/holdings/cash_position.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/holding_repository.dart';
import 'package:delivery/domain/repositories/task_repository.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/core/app/app_shell.dart';
import 'package:delivery/presentation/features/holdings/pages/holdings_page.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';

void main() {
  testWidgets('the cash tab shows the amount still to hand over', (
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
            child: AppShell(
              driver: _driver,
              holdings: _FixedHoldings(
                const CashPosition(
                  holdings: [
                    CashHolding(
                      currency: InvoiceCurrency.syp,
                      collected: '30000.00',
                      handedOver: '0.00',
                      held: '30000.00',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('العهدة'));
    await tester.pumpAndSettle();
    expect(find.text('30,000 ل.س'), findsWidgets);
    expect(find.text('للتسليم لصاحب المنصة'), findsOneWidget);
    expect(find.text('قبضته'), findsOneWidget);
    expect(find.text('سلّمته'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty cash position says nothing is due', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: HoldingsPage(repository: _FixedHoldings(CashPosition(holdings: []))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('holdings-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

const DriverProfile _driver = DriverProfile(
  id: 4,
  role: 'DRIVER',
  mobileNumber: '0999111222',
  status: 'ACTIVE',
);

class _FixedHoldings implements HoldingRepository {
  const _FixedHoldings(this.position);

  final CashPosition position;

  @override
  Future<Either<Failure, CashPosition>> readPosition() async {
    return Right(position);
  }
}

class _EmptyTasks implements TaskRepository {
  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    return const Right([]);
  }
}
