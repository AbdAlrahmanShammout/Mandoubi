import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/theme/app_theme.dart';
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
import 'package:delivery/domain/repositories/delivery_repository.dart';
import 'package:delivery/domain/repositories/task_repository.dart';
import 'package:delivery/domain/usecase/delivery/record_delivery_use_case.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_bloc.dart';
import 'package:delivery/presentation/features/delivery/delivery_labels.dart';
import 'package:delivery/presentation/features/delivery/pages/delivery_result_page.dart';
import 'package:delivery/presentation/features/delivery/delivery_result_route.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';
import 'package:delivery/presentation/features/tasks/pages/tasks_page.dart';

void main() {
  testWidgets('a paid result is sent once and shows the time and driver', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _HoldingDelivery repository = _HoldingDelivery();
    final DeliveryBloc bloc = DeliveryBloc(RecordDeliveryUseCase(repository));
    addTearDown(bloc.close);
    await tester.pumpWidget(_resultApp(bloc));
    await tester.tap(find.byKey(const Key('delivery-submit')));
    await tester.pump();
    expect(find.text('اختر نتيجة التسليم'), findsOneWidget);
    expect(repository.calls, 0);
    await tester.tap(find.byKey(const Key('result-DELIVERED_PAID')));
    await tester.pump();
    expect(find.byKey(const Key('delivery-recipient')), findsOneWidget);
    expect(find.byKey(const Key('reason-PHARMACY_CLOSED')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('delivery-recipient')),
      'لينا حسن',
    );
    await tester.tap(find.byKey(const Key('delivery-submit')));
    await tester.pump();
    expect(repository.calls, 1);
    final FilledButton button = tester.widget<FilledButton>(
      find.byKey(const Key('delivery-submit')),
    );
    expect(button.onPressed, isNull);
    repository.release.complete();
    await tester.pumpAndSettle();
    expect(find.text('تم تسجيل النتيجة'), findsOneWidget);
    expect(find.text('المستلم لينا حسن'), findsOneWidget);
    expect(
      find.text('وقت التسجيل ${DeliveryLabels.time(_occurredAt)}'),
      findsOneWidget,
    );
    expect(find.text('رقم السائق 9'), findsOneWidget);
    expect(find.text('رفض'), findsNothing);
    expect(find.text('إعادة تعيين'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a missed delivery requires a reason from the fixed list', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _HoldingDelivery repository = _HoldingDelivery(wait: false);
    final DeliveryBloc bloc = DeliveryBloc(RecordDeliveryUseCase(repository));
    addTearDown(bloc.close);
    await tester.pumpWidget(_resultApp(bloc));
    await tester.tap(find.byKey(const Key('result-NOT_DELIVERED')));
    await tester.pump();
    expect(find.text('الصيدلية مغلقة'), findsOneWidget);
    expect(find.text('لا يتوفر مبلغ الدفع'), findsOneWidget);
    expect(find.byKey(const Key('delivery-recipient')), findsNothing);
    await tester.tap(find.byKey(const Key('delivery-submit')));
    await tester.pump();
    expect(find.text('اختر سبب عدم التسليم'), findsOneWidget);
    expect(repository.calls, 0);
    await tester.tap(find.byKey(const Key('reason-PAYMENT_UNAVAILABLE')));
    await tester.enterText(
      find.byKey(const Key('delivery-note')),
      'راجع لاحقاً',
    );
    await tester.tap(find.byKey(const Key('delivery-submit')));
    await tester.pumpAndSettle();
    expect(repository.calls, 1);
    expect(repository.last?.result, DeliveryResult.notDelivered);
    expect(repository.last?.reason, NonDeliveryReason.paymentUnavailable);
    expect(repository.last?.recipientName, isNull);
    expect(repository.last?.note, 'راجع لاحقاً');
    expect(find.text('لا يتوفر مبلغ الدفع'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recording the last invoice returns to an empty task list', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _MutableTasks repository = _MutableTasks([_task(invoiceId: 10)]);
    final TasksBloc bloc = TasksBloc(ListAssignedTasksUseCase(repository))
      ..add(const TasksStarted());
    addTearDown(bloc.close);
    await tester.pumpWidget(
      _tasksApp(
        bloc,
        openResult: (BuildContext context, DeliveryTask task) async {
          repository.tasks = [];
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stop-0999100001')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('record-result-10')));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد مهام تسليم'), findsOneWidget);
    expect(find.byKey(const Key('task-invoice-10')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Widget _resultApp(DeliveryBloc bloc) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: BlocProvider<DeliveryBloc>.value(
        value: bloc,
        child: DeliveryResultPage(task: _task(invoiceId: 10)),
      ),
    ),
  );
}

Widget _tasksApp(TasksBloc bloc, {required DeliveryResultOpener openResult}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: BlocProvider<TasksBloc>.value(
        value: bloc,
        child: TasksPage(openResult: openResult),
      ),
    ),
  );
}

class _HoldingDelivery implements DeliveryRepository {
  _HoldingDelivery({this.wait = true});

  final bool wait;
  final Completer<void> release = Completer<void>();
  int calls = 0;
  DeliverySubmission? last;

  @override
  Future<Either<Failure, RecordedDelivery>> record(
    DeliverySubmission submission,
  ) async {
    calls += 1;
    last = submission;
    if (wait) {
      await release.future;
    }
    return Right(
      RecordedDelivery(
        id: 3,
        assignmentId: 8,
        invoiceId: submission.invoiceId,
        driverId: 9,
        result: submission.result,
        reason: submission.reason,
        note: submission.note,
        recipientName: submission.recipientName,
        occurredAt: _occurredAt,
        invoiceStatus: submission.result.apiValue,
      ),
    );
  }
}

class _MutableTasks implements TaskRepository {
  _MutableTasks(this.tasks);

  List<DeliveryTask> tasks;

  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    return Right(List<DeliveryTask>.from(tasks));
  }
}

final DateTime _occurredAt = DateTime.utc(2026, 11, 15, 8, 30);

DeliveryTask _task({required int invoiceId}) {
  return DeliveryTask(
    id: 1,
    invoiceId: invoiceId,
    orderId: 4,
    driverId: 9,
    pharmacyName: 'صيدلية النور',
    pharmacyMobile: '0999100001',
    pharmacyAddress: 'حمص',
    invoice: AssignedInvoice(
      id: invoiceId,
      orderId: 4,
      category: ProductCategory.nationalMedicine,
      status: 'ASSIGNED',
      totals: const [
        MoneyTotal(currency: InvoiceCurrency.syp, amount: '120000.00'),
      ],
    ),
  );
}
