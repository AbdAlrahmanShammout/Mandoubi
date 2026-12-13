import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';
import 'package:pharmacy/domain/usecase/invoice/add_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/change_paid_quantity_use_case.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/usecase/invoice/load_order_minimum_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/load_working_invoice_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/remove_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/submit_invoice_use_case.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';
import 'package:pharmacy/domain/usecase/orders/list_most_requested_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/list_orders_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/read_order_use_case.dart';
import 'package:pharmacy/presentation/core/app/app_shell.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';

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

  testWidgets('shell title and navigation use the phone scale', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final InvoiceBloc invoiceBloc = _invoiceBloc();
    final OrdersBloc ordersBloc = _ordersBloc();
    addTearDown(invoiceBloc.close);
    addTearDown(ordersBloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<InvoiceBloc>.value(value: invoiceBloc),
              BlocProvider<OrdersBloc>.value(value: ordersBloc),
            ],
            child: const AppShell(),
          ),
        ),
      ),
    );
    final Text title = tester.widget<Text>(
      find.byKey(const Key('shell-page-title')),
    );
    expect(title.style?.fontSize, AppTypeScale.pageTitle);
    expect(find.text('الفاتورة'), findsOneWidget);
    await tester.tap(find.text('الفاتورة'));
    await tester.pumpAndSettle();
    final Text invoiceTitle = tester.widget<Text>(
      find.byKey(const Key('shell-page-title')),
    );
    expect(invoiceTitle.data, 'الفاتورة');
    expect(invoiceTitle.style?.fontSize, AppTypeScale.pageTitle);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the invoice destination shows how many products are on it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final InvoiceBloc invoiceBloc = _invoiceBloc();
    final OrdersBloc ordersBloc = _ordersBloc();
    addTearDown(invoiceBloc.close);
    addTearDown(ordersBloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<InvoiceBloc>.value(value: invoiceBloc),
              BlocProvider<OrdersBloc>.value(value: ordersBloc),
            ],
            child: const AppShell(invoiceLineCount: 2),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('invoice-count')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _IdleInvoiceRepository implements InvoiceRepository {
  @override
  Future<Either<Failure, WorkingInvoice>> read(int pharmacyId) async {
    return const Right(WorkingInvoice.empty());
  }

  @override
  Future<Either<Failure, WorkingInvoice>> save(
    int pharmacyId,
    WorkingInvoice invoice,
  ) async {
    return Right(invoice);
  }

  @override
  Future<Either<Failure, SubmittedOrder>> submit(WorkingInvoice invoice) async {
    return const Left(ServerFailure('unused'));
  }

  @override
  Future<Either<Failure, OrderMinimum>> readMinimum() async {
    return const Right(
      OrderMinimum(minimumSyp: '0.00', minimumUsd: '0.00'),
    );
  }
}

InvoiceBloc _invoiceBloc() {
  final InvoiceRepository repository = _IdleInvoiceRepository();
  return InvoiceBloc(
    LoadWorkingInvoiceUseCase(repository),
    AddInvoiceLineUseCase(repository),
    ChangePaidQuantityUseCase(repository),
    RemoveInvoiceLineUseCase(repository),
    SubmitInvoiceUseCase(repository),
    LoadOrderMinimumUseCase(repository),
  );
}

OrdersBloc _ordersBloc() {
  final OrderRepository repository = _IdleOrderRepository();
  return OrdersBloc(
    ListOrdersUseCase(repository),
    ReadOrderUseCase(repository),
    ListMostRequestedUseCase(repository),
  );
}

class _IdleOrderRepository implements OrderRepository {
  @override
  Future<Either<Failure, List<PharmacyOrder>>> listOrders() async {
    return const Right([]);
  }

  @override
  Future<Either<Failure, PharmacyOrder>> readOrder(int id) async {
    return const Left(ServerFailure('unused'));
  }

  @override
  Future<Either<Failure, MostRequestedPage>> listMostRequested({
    required int limit,
    required int offset,
  }) async {
    return const Right(MostRequestedPage.empty());
  }
}
