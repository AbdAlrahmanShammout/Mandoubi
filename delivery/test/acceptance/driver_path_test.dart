import 'dart:async';

import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/session/session_signals.dart';
import 'package:delivery/data/dto/delivery/recorded_delivery_dto.dart';
import 'package:delivery/data/dto/tasks/delivery_task_dto.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/delivery_submission.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/entities/tasks/assigned_invoice.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';
import 'package:delivery/domain/repositories/delivery_repository.dart';
import 'package:delivery/domain/repositories/task_repository.dart';
import 'package:delivery/domain/usecase/auth/read_current_driver_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_in_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_out_use_case.dart';
import 'package:delivery/domain/usecase/delivery/record_delivery_use_case.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/core/app/delivery_app.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_bloc.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_event.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_state.dart';
import 'package:delivery/presentation/features/delivery/pages/delivery_result_page.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_state.dart';

void main() {
  testWidgets(
    'a driver records paid, unpaid, and missed invoices, and only the paid one is held',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final _MemoryAuth auth = _MemoryAuth();
      final _Ledger ledger = _Ledger(_assignedTasks());
      final AuthBloc authBloc = AuthBloc(
        SignInUseCase(auth),
        SignOutUseCase(auth),
        ReadCurrentDriverUseCase(auth),
        SessionSignals(),
      )..add(const SessionChecked());
      final TasksBloc tasks = TasksBloc(ListAssignedTasksUseCase(ledger))
        ..add(const TasksStarted());
      addTearDown(authBloc.close);
      addTearDown(tasks.close);
      await tester.pumpWidget(
        DeliveryApp(
          authBloc: authBloc,
          tasksBloc: tasks,
          openResult: (BuildContext context, DeliveryTask task) {
            return Navigator.of(context).push<bool>(
              MaterialPageRoute<bool>(
                builder: (BuildContext routeContext) {
                  return BlocProvider<DeliveryBloc>(
                    create: (_) => DeliveryBloc(RecordDeliveryUseCase(ledger)),
                    child: DeliveryResultPage(task: task),
                  );
                },
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '+963911000222');
      await tester.enterText(find.byType(TextField).at(1), 'secret12');
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      expect(find.text('عدد الفواتير 3'), findsOneWidget);
      expect(find.text('رفض'), findsNothing);
      expect(find.text('إعادة تعيين'), findsNothing);
      await tester.tap(find.byKey(const Key('stop-0999100001')));
      await tester.pumpAndSettle();
      await _record(
        tester,
        invoiceId: 10,
        resultKey: 'result-DELIVERED_PAID',
        recipient: 'لينا حسن',
      );
      expect(find.byKey(const Key('task-invoice-10')), findsNothing);
      expect(find.byKey(const Key('task-invoice-11')), findsOneWidget);
      await _record(
        tester,
        invoiceId: 11,
        resultKey: 'result-DELIVERED_UNPAID',
        recipient: 'سامر علي',
      );
      expect(find.byKey(const Key('task-invoice-11')), findsNothing);
      expect(find.byKey(const Key('task-invoice-12')), findsOneWidget);
      await _record(
        tester,
        invoiceId: 12,
        resultKey: 'result-NOT_DELIVERED',
        reasonKey: 'reason-PHARMACY_CLOSED',
      );
      expect(find.text('لا توجد مهام تسليم'), findsOneWidget);
      expect(ledger.submissions.map((DeliverySubmission item) => item.result), [
        DeliveryResult.deliveredPaid,
        DeliveryResult.deliveredUnpaid,
        DeliveryResult.notDelivered,
      ]);
      expect(ledger.holdings, hasLength(1));
      expect(ledger.holdings.single.currency, InvoiceCurrency.syp);
      expect(ledger.holdings.single.amount, '120000.00');
      expect(find.text('رفض'), findsNothing);
      expect(find.text('إعادة تعيين'), findsNothing);
      expect(find.text('4242'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'the task list and the three results have no reject or reassign action',
    () async {
      final _Ledger ledger = _Ledger(_assignedTasks());
      final TasksBloc tasks = TasksBloc(ListAssignedTasksUseCase(ledger))
        ..add(const TasksStarted());
      addTearDown(tasks.close);
      await tasks.stream.firstWhere(
        (TasksState state) => state.tasks.length == 3,
      );
      await _submit(
        ledger,
        invoiceId: 10,
        result: DeliveryResult.deliveredPaid,
        recipientName: 'لينا حسن',
      );
      await _submit(
        ledger,
        invoiceId: 11,
        result: DeliveryResult.deliveredUnpaid,
        recipientName: 'سامر علي',
      );
      await _submit(
        ledger,
        invoiceId: 12,
        result: DeliveryResult.notDelivered,
        reason: NonDeliveryReason.paymentUnavailable,
      );
      final Completer<void> done = Completer<void>();
      tasks.add(TasksRefreshRequested(done));
      await done.future;
      expect(tasks.state.tasks, isEmpty);
      expect(ledger.holdings, hasLength(1));
      expect(ledger.holdings.single.amount, '120000.00');
      expect(
        [
          _taskAction(const TasksStarted()),
          _taskAction(TasksRefreshRequested(Completer<void>())),
          _taskAction(const StopOpened('stop')),
          _taskAction(const TasksStepBack()),
          _deliveryAction(
            const DeliveryResultChosen(DeliveryResult.deliveredPaid),
          ),
          _deliveryAction(
            const DeliveryReasonChosen(NonDeliveryReason.pharmacyClosed),
          ),
          _deliveryAction(
            const DeliverySubmitted(
              invoiceId: 10,
              recipientName: 'لينا حسن',
              note: '',
            ),
          ),
        ],
        ['load', 'refresh', 'open', 'back', 'result', 'reason', 'submit'],
      );
    },
  );

  test('assignment and result payloads stay aligned with the entities', () {
    final DeliveryTask task = DeliveryTaskDto.fromJson(const {
      'id': 1,
      'invoiceId': 10,
      'orderId': 4,
      'driverId': 9,
      'pharmacyName': 'صيدلية النور',
      'pharmacyMobile': '0999100001',
      'pharmacyAddress': 'حمص',
      'createdAt': '2026-11-15T08:00:00.000Z',
      'updatedAt': '2026-11-15T08:00:00.000Z',
      'invoice': {
        'id': 10,
        'orderId': 4,
        'category': 'NATIONAL_MEDICINE',
        'status': 'ASSIGNED',
        'totals': [
          {'currency': 'SYP', 'amount': '120000.00'},
        ],
        'items': [],
      },
    }).toEntity();
    expect(task.pharmacyName, 'صيدلية النور');
    expect(task.invoice.category, ProductCategory.nationalMedicine);
    expect(task.invoice.totals.single.currency, InvoiceCurrency.syp);
    expect(task.invoice.hasAmountToCollect, isTrue);
    final RecordedDelivery paid = RecordedDeliveryDto.fromJson(const {
      'id': 3,
      'assignmentId': 1,
      'invoiceId': 10,
      'driverId': 9,
      'result': 'DELIVERED_PAID',
      'nonDeliveryReason': null,
      'note': null,
      'recipientName': 'لينا حسن',
      'occurredAt': '2026-11-15T08:30:00.000Z',
      'invoiceStatus': 'DELIVERED_PAID',
      'createdAt': '2026-11-15T08:30:00.000Z',
      'updatedAt': '2026-11-15T08:30:00.000Z',
    }).toEntity();
    expect(paid.result, DeliveryResult.deliveredPaid);
    expect(paid.driverId, 9);
    expect(paid.recipientName, 'لينا حسن');
    final RecordedDelivery missed = RecordedDeliveryDto.fromJson(const {
      'id': 4,
      'assignmentId': 1,
      'invoiceId': 12,
      'driverId': 9,
      'result': 'NOT_DELIVERED',
      'nonDeliveryReason': 'PHARMACY_CLOSED',
      'note': null,
      'recipientName': null,
      'occurredAt': '2026-11-15T08:40:00.000Z',
      'invoiceStatus': 'NOT_DELIVERED',
    }).toEntity();
    expect(missed.reason, NonDeliveryReason.pharmacyClosed);
    expect(missed.recipientName, isNull);
    expect(
      () => const MoneyTotalDto(currency: 'EUR', amount: '1.00').toEntity(),
      throwsFormatException,
    );
  });
}

Future<void> _record(
  WidgetTester tester, {
  required int invoiceId,
  required String resultKey,
  String? recipient,
  String? reasonKey,
}) async {
  await tester.ensureVisible(find.byKey(Key('record-result-$invoiceId')));
  await tester.tap(find.byKey(Key('record-result-$invoiceId')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(resultKey)));
  await tester.pumpAndSettle();
  if (recipient != null) {
    await tester.enterText(
      find.byKey(const Key('delivery-recipient')),
      recipient,
    );
  }
  if (reasonKey != null) {
    await tester.ensureVisible(find.byKey(Key(reasonKey)));
    await tester.tap(find.byKey(Key(reasonKey)));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.byKey(const Key('delivery-submit')));
  await tester.tap(find.byKey(const Key('delivery-submit')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('delivery-recorded')), findsOneWidget);
  expect(find.text('رقم السائق 9'), findsOneWidget);
  await tester.tap(find.byKey(const Key('delivery-done')));
  await tester.pumpAndSettle();
}

Future<void> _submit(
  _Ledger ledger, {
  required int invoiceId,
  required DeliveryResult result,
  String recipientName = '',
  NonDeliveryReason? reason,
}) async {
  final DeliveryBloc bloc = DeliveryBloc(RecordDeliveryUseCase(ledger));
  final Future<DeliveryState> recorded = bloc.stream.firstWhere(
    (DeliveryState state) => state.recorded != null,
  );
  bloc.add(DeliveryResultChosen(result));
  if (reason != null) {
    bloc.add(DeliveryReasonChosen(reason));
  }
  bloc.add(
    DeliverySubmitted(
      invoiceId: invoiceId,
      recipientName: recipientName,
      note: '',
    ),
  );
  await recorded;
  await bloc.close();
}

/// A new task or delivery event has to be named here, so reject and reassign cannot appear quietly.
String _taskAction(TasksEvent event) {
  return switch (event) {
    TasksStarted() => 'load',
    TasksRefreshRequested() => 'refresh',
    StopOpened() => 'open',
    TasksStepBack() => 'back',
    TaskInvoiceOpened() => 'open-invoice',
  };
}

String _deliveryAction(DeliveryEvent event) {
  return switch (event) {
    DeliveryResultChosen() => 'result',
    DeliveryReasonChosen() => 'reason',
    DeliverySubmitted() => 'submit',
  };
}

const DriverProfile _driver = DriverProfile(
  id: 8,
  role: 'DRIVER',
  mobileNumber: '+963911000222',
  status: 'ACTIVE',
);

class _MemoryAuth implements AuthRepository {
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

/// Open tasks plus the collection an admin settlement would receive.
class _Ledger implements TaskRepository, DeliveryRepository {
  _Ledger(this.tasks);

  List<DeliveryTask> tasks;
  final List<DeliverySubmission> submissions = [];
  final List<MoneyTotal> holdings = [];

  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    return Right(List<DeliveryTask>.from(tasks));
  }

  @override
  Future<Either<Failure, RecordedDelivery>> record(
    DeliverySubmission submission,
  ) async {
    final DeliveryTask task = tasks.firstWhere(
      (DeliveryTask item) => item.invoiceId == submission.invoiceId,
    );
    submissions.add(submission);
    if (submission.result == DeliveryResult.deliveredPaid) {
      holdings.addAll(task.invoice.totals);
    }
    tasks = [
      for (final DeliveryTask item in tasks)
        if (item.invoiceId != submission.invoiceId) item,
    ];
    return Right(
      RecordedDelivery(
        id: submissions.length,
        assignmentId: task.id,
        invoiceId: submission.invoiceId,
        driverId: 9,
        result: submission.result,
        reason: submission.reason,
        note: submission.note,
        recipientName: submission.recipientName,
        occurredAt: DateTime.utc(2026, 11, 15, 8, 30),
        invoiceStatus: submission.result.apiValue,
      ),
    );
  }
}

List<DeliveryTask> _assignedTasks() {
  return [
    _task(
      id: 1,
      invoiceId: 10,
      orderId: 4,
      category: ProductCategory.nationalMedicine,
      currency: InvoiceCurrency.syp,
      amount: '120000.00',
      status: 'ASSIGNED',
    ),
    _task(
      id: 2,
      invoiceId: 11,
      orderId: 5,
      category: ProductCategory.foreignMedicine,
      currency: InvoiceCurrency.usd,
      amount: '8.50',
      status: 'OUT_FOR_DELIVERY',
    ),
    _task(
      id: 3,
      invoiceId: 12,
      orderId: 4,
      category: ProductCategory.accessory,
      currency: InvoiceCurrency.syp,
      amount: '2000.00',
      status: 'ASSIGNED',
    ),
  ];
}

DeliveryTask _task({
  required int id,
  required int invoiceId,
  required int orderId,
  required ProductCategory category,
  required InvoiceCurrency currency,
  required String amount,
  required String status,
}) {
  return DeliveryTask(
    id: id,
    invoiceId: invoiceId,
    orderId: orderId,
    driverId: 9,
    pharmacyName: 'صيدلية النور',
    pharmacyMobile: '0999100001',
    pharmacyAddress: 'حمص',
    invoice: AssignedInvoice(
      id: invoiceId,
      orderId: orderId,
      category: category,
      status: status,
      totals: [MoneyTotal(currency: currency, amount: amount)],
    ),
  );
}
