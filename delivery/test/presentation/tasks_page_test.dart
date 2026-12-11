import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/core/theme/app_theme.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/entities/tasks/assigned_invoice.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/task_repository.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/core/app/app_shell.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';

void main() {
  testWidgets(
    'stops stay in server order and an invoice shows what to collect',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final TasksBloc bloc = TasksBloc(
        ListAssignedTasksUseCase(
          _MemoryTasks([
            _task(
              id: 1,
              invoiceId: 10,
              orderId: 4,
              pharmacy: 'صيدلية النور',
              mobile: '0999100001',
              category: ProductCategory.nationalMedicine,
              currency: InvoiceCurrency.syp,
              amount: '120000.00',
              status: 'ASSIGNED',
            ),
            _task(
              id: 2,
              invoiceId: 11,
              orderId: 5,
              pharmacy: 'صيدلية الشفاء',
              mobile: '0999100002',
              category: ProductCategory.foreignMedicine,
              currency: InvoiceCurrency.usd,
              amount: '8.50',
              status: 'OUT_FOR_DELIVERY',
            ),
            _task(
              id: 3,
              invoiceId: 12,
              orderId: 4,
              pharmacy: 'صيدلية النور',
              mobile: '0999100001',
              category: ProductCategory.accessory,
              currency: InvoiceCurrency.syp,
              amount: '2000.00',
              status: 'ASSIGNED',
            ),
          ]),
        ),
      )..add(const TasksStarted());
      addTearDown(bloc.close);
      await tester.pumpWidget(_app(bloc));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const Key('stop-0999100001'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('stop-0999100002'))).dy,
        ),
      );
      expect(find.text('عدد الفواتير 2'), findsOneWidget);
      await tester.tap(find.byKey(const Key('stop-0999100001')));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const Key('task-invoice-10'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('task-invoice-12'))).dy,
        ),
      );
      expect(find.text('أدوية وطنية'), findsOneWidget);
      expect(find.text('إكسسوارات'), findsOneWidget);
      expect(find.textContaining('تم تعيين سائق'), findsNWidgets(2));
      expect(find.textContaining('120,000 ل.س'), findsNWidgets(2));
      expect(find.textContaining('2,000 ل.س'), findsNWidgets(2));
      expect(find.text('تسجيل النتيجة'), findsNWidgets(2));
      expect(find.text('4242'), findsNothing);
      expect(find.text('رفض'), findsNothing);
      expect(find.text('إعادة تعيين'), findsNothing);
      await tester.tap(find.byKey(const Key('stop-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stop-0999100002')));
      await tester.pumpAndSettle();
      expect(find.text('أدوية أجنبية'), findsOneWidget);
      expect(find.textContaining('في الطريق'), findsOneWidget);
      expect(find.textContaining('8.5 USD'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _app(TasksBloc bloc) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: BlocProvider<TasksBloc>.value(
        value: bloc,
        child: const AppShell(
          driver: DriverProfile(
            id: 4,
            role: 'DRIVER',
            mobileNumber: '0999111222',
            status: 'ACTIVE',
          ),
        ),
      ),
    ),
  );
}

class _MemoryTasks implements TaskRepository {
  _MemoryTasks(this.tasks);

  final List<DeliveryTask> tasks;

  @override
  Future<Either<Failure, List<DeliveryTask>>> listAssigned() async {
    return Right(tasks);
  }
}

DeliveryTask _task({
  required int id,
  required int invoiceId,
  required int orderId,
  required String pharmacy,
  required String mobile,
  required ProductCategory category,
  required InvoiceCurrency currency,
  required String amount,
  required String status,
}) {
  return DeliveryTask(
    id: id,
    invoiceId: invoiceId,
    orderId: orderId,
    driverId: 4242,
    pharmacyName: pharmacy,
    pharmacyMobile: mobile,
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
