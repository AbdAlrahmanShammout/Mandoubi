import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice_item.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';
import 'package:pharmacy/domain/usecase/invoice/add_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/change_paid_quantity_use_case.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/usecase/invoice/load_order_minimum_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/load_working_invoice_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/remove_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/submit_invoice_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/list_most_requested_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/list_orders_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/read_order_use_case.dart';
import 'package:pharmacy/presentation/features/home/pages/home_page.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';
import 'package:pharmacy/presentation/features/orders/pages/orders_page.dart';

void main() {
  testWidgets('history stays newest first and a rejection stays read-only', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final PharmacyOrder older = _order(id: 1);
    final PharmacyOrder newer = _order(
      id: 2,
      status: 'READY',
      invoices: [
        _invoice(
          id: 8,
          status: 'REJECTED',
          reason: 'نفد المخزون',
          note: 'اتصل لاحقاً',
        ),
      ],
    );
    final OrdersBloc bloc = _ordersBloc(
      _MemoryOrderRepository(orders: [older, newer], detail: newer),
    )..add(const OrdersStarted());
    addTearDown(bloc.close);
    await tester.pumpWidget(_ordersApp(bloc));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('order-row-2'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('order-row-1'))).dy),
    );
    await tester.tap(find.byKey(const Key('order-row-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('جاهز للتوصيل'), findsOneWidget);
    expect(find.byKey(const Key('order-invoice-8')), findsOneWidget);
    await tester.tap(find.byKey(const Key('order-invoice-8')));
    await tester.pumpAndSettle();
    expect(find.textContaining('مرفوضة'), findsOneWidget);
    expect(find.text('نفد المخزون'), findsOneWidget);
    expect(find.text('اتصل لاحقاً'), findsOneWidget);
    expect(find.text('الكمية المدفوعة'), findsOneWidget);
    expect(find.text('العدد المجاني'), findsOneWidget);
    expect(find.text('المجموع الكلي'), findsOneWidget);
    expect(find.text('4'), findsWidgets);
    expect(find.text('5'), findsWidgets);
    expect(find.text('4242'), findsNothing);
    expect(find.text('تعديل'), findsNothing);
    expect(find.text('إلغاء'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('accepted invoice shows the review notes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final PharmacyOrder accepted = _order(
      id: 5,
      status: 'READY',
      invoices: [
        _invoice(
          id: 12,
          status: 'APPROVED',
          notes: 'الكمية المتاحة أقل من المطلوب',
        ),
      ],
    );
    final OrdersBloc bloc = _ordersBloc(
      _MemoryOrderRepository(orders: [accepted], detail: accepted),
    )..add(const OrdersStarted());
    addTearDown(bloc.close);
    await tester.pumpWidget(_ordersApp(bloc));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('order-row-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('order-invoice-12')));
    await tester.pumpAndSettle();
    expect(find.text('الملاحظات'), findsOneWidget);
    expect(find.text('الكمية المتاحة أقل من المطلوب'), findsOneWidget);
    expect(find.byKey(const Key('invoice-notes')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows the server ranking and the newest orders first', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _MemoryOrderRepository repository = _MemoryOrderRepository(
      orders: [_order(id: 1), _order(id: 4)],
      requested: MostRequestedPage(
        items: [
          MostRequestedProduct(
            product: _catalog(id: 2, name: 'ب'),
            requestedQuantity: 9,
          ),
          MostRequestedProduct(
            product: _catalog(id: 3, name: 'أ'),
            requestedQuantity: 2,
          ),
        ],
        total: 2,
        limit: 5,
        offset: 0,
      ),
    );
    final OrdersBloc orders = _ordersBloc(repository)
      ..add(const OrdersStarted());
    final InvoiceBloc invoice = _invoiceBloc();
    addTearDown(orders.close);
    addTearDown(invoice.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<OrdersBloc>.value(value: orders),
          BlocProvider<InvoiceBloc>.value(value: invoice),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: HomePage(onOpenInvoice: _noop, onOpenOrders: _noop),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.requestedLimit, OrdersBloc.homeRequestLimit);
    expect(
      tester.getTopLeft(find.byKey(const Key('home-order-4'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('home-order-1'))).dy),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('most-requested-2'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('most-requested-3'))).dy),
    );
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}

Widget _ordersApp(OrdersBloc bloc) {
  return BlocProvider<OrdersBloc>.value(
    value: bloc,
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: OrdersPage()),
      ),
    ),
  );
}

OrdersBloc _ordersBloc(_MemoryOrderRepository repository) {
  return OrdersBloc(
    ListOrdersUseCase(repository),
    ReadOrderUseCase(repository),
    ListMostRequestedUseCase(repository),
  );
}

InvoiceBloc _invoiceBloc() {
  final _EmptyInvoiceRepository repository = _EmptyInvoiceRepository();
  return InvoiceBloc(
    LoadWorkingInvoiceUseCase(repository),
    AddInvoiceLineUseCase(repository),
    ChangePaidQuantityUseCase(repository),
    RemoveInvoiceLineUseCase(repository),
    SubmitInvoiceUseCase(repository),
    LoadOrderMinimumUseCase(repository),
  )..add(const InvoiceStarted(1));
}

PharmacyOrder _order({
  required int id,
  String status = 'PENDING',
  List<PharmacyInvoice>? invoices,
}) {
  final List<PharmacyInvoice> lines = invoices ?? [_invoice()];
  return PharmacyOrder(
    id: id,
    pharmacyId: 7,
    pharmacyName: 'صيدلية الشفاء',
    status: status,
    invoiceCount: lines.length,
    totals: const [
      InvoiceMoneyTotal(currency: InvoiceCurrency.syp, amount: '60000.00'),
    ],
    invoices: lines,
    createdAt: DateTime.utc(2026, 11, 13),
  );
}

PharmacyInvoice _invoice({
  int id = 3,
  String status = 'PENDING',
  String? reason,
  String? note,
  String? notes,
}) {
  return PharmacyInvoice(
    id: id,
    orderId: 2,
    category: ProductCategory.nationalMedicine,
    status: status,
    rejectionReasonLabel: reason,
    customReason: note,
    notes: notes,
    totals: const [
      InvoiceMoneyTotal(currency: InvoiceCurrency.syp, amount: '60000.00'),
    ],
    items: [_item()],
    createdAt: DateTime.utc(2026, 11, 13),
  );
}

PharmacyInvoiceItem _item() {
  return const PharmacyInvoiceItem(
    id: 11,
    productId: 9,
    productName: 'باراسيتامول 500',
    barcode: '6281000000001',
    paidQuantity: 4,
    freeQuantity: 1,
    totalQuantity: 5,
    unitPrice: '15000.00',
    consumerUnitPrice: '20000.00',
    currency: InvoiceCurrency.syp,
    lineAmount: '60000.00',
    primaryWarehouseId: 4242,
    offerPaidUnits: 4,
    offerFreeUnits: 1,
  );
}

CatalogProduct _catalog({required int id, required String name}) {
  return CatalogProduct(
    id: id,
    name: name,
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: ProductCategory.nationalMedicine,
    availability: ProductAvailability.available,
    status: ProductStatus.active,
    invoiceCurrency: InvoiceCurrency.syp,
    pharmacyUnitPrice: '15000.00',
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: 20,
    availableQuantity: 16,
    limitedQuantity: false,
    offerActive: false,
    offerPaidUnits: null,
    offerFreeUnits: null,
    offerStartsAt: null,
    offerEndsAt: null,
  );
}

class _MemoryOrderRepository implements OrderRepository {
  _MemoryOrderRepository({
    required this.orders,
    this.detail,
    this.requested = const MostRequestedPage.empty(),
  });

  final List<PharmacyOrder> orders;
  final PharmacyOrder? detail;
  final MostRequestedPage requested;
  int? requestedLimit;

  @override
  Future<Either<Failure, List<PharmacyOrder>>> listOrders() async {
    return Right(orders);
  }

  @override
  Future<Either<Failure, PharmacyOrder>> readOrder(int id) async {
    final PharmacyOrder? order = detail;
    if (order == null) {
      return const Left(ServerFailure('missing'));
    }
    return Right(order);
  }

  @override
  Future<Either<Failure, MostRequestedPage>> listMostRequested({
    required int limit,
    required int offset,
  }) async {
    requestedLimit = limit;
    return Right(requested);
  }
}

class _EmptyInvoiceRepository implements InvoiceRepository {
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
    return Right(OrderMinimum.open());
  }
}
