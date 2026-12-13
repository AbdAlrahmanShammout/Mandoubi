import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/session/session_signals.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/money_amount.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice_item.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/auth_repository.dart';
import 'package:pharmacy/domain/repositories/catalog_repository.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';
import 'package:pharmacy/domain/usecase/auth/read_current_pharmacy_use_case.dart';
import 'package:pharmacy/domain/usecase/auth/sign_in_use_case.dart';
import 'package:pharmacy/domain/usecase/auth/sign_out_use_case.dart';
import 'package:pharmacy/domain/usecase/catalog/read_catalog_product_use_case.dart';
import 'package:pharmacy/domain/usecase/catalog/search_catalog_use_case.dart';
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
import 'package:pharmacy/presentation/core/app/app_shell.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_event.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_state.dart';
import 'package:pharmacy/presentation/features/auth/pages/sign_in_page.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_bloc.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_row.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_state.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';

void main() {
  testWidgets(
    'a pharmacy signs in, splits three categories, and reads a rejection',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final _MemoryAuth auth = _MemoryAuth();
      final _MemoryCatalog catalog = _MemoryCatalog(_products());
      final _MemoryOrders orders = _MemoryOrders();
      final _MemoryInvoice invoices = _MemoryInvoice(orders);
      final AuthBloc authBloc = _authBloc(auth)..add(const SessionChecked());
      final CatalogBloc catalogBloc = _catalogBloc(catalog);
      final InvoiceBloc invoiceBloc = _invoiceBloc(invoices);
      final OrdersBloc ordersBloc = _ordersBloc(orders);
      addTearDown(authBloc.close);
      addTearDown(catalogBloc.close);
      addTearDown(invoiceBloc.close);
      addTearDown(ordersBloc.close);
      await tester.pumpWidget(
        _PathHost(
          authBloc: authBloc,
          catalogBloc: catalogBloc,
          invoiceBloc: invoiceBloc,
          ordersBloc: ordersBloc,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('صيدلية النور'), findsNothing);
      await tester.enterText(find.byType(TextField).at(0), '99110001');
      await tester.enterText(find.byType(TextField).at(1), 'secret12');
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      expect(auth.signInCount, 1);
      expect(auth.mobile, '0999110001');
      expect(find.text('صيدلية النور'), findsOneWidget);
      await tester.tap(find.text('المنتجات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أدوية وطنية'));
      await tester.pumpAndSettle();
      expect(catalog.queries.single.category, ProductCategory.nationalMedicine);
      expect(catalog.queries.single.search, isNull);
      expect(find.text('هذا المنتج غير متاح'), findsOneWidget);
      expect(_addButton('أموكسيسيلين موقوف'), findsNothing);
      await tester.tap(_addButton('باراسيتامول 500'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quantity-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التصنيفات'));
      await tester.pumpAndSettle();
      await _search(tester, 'أمو');
      expect(catalog.queries.last.search, 'أمو');
      expect(_addButton('أموكسيسيلين موقوف'), findsNothing);
      await tester.tap(_addButton('أموكسيسيلين أجنبي'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quantity-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التصنيفات'));
      await tester.pumpAndSettle();
      await _search(tester, '6281000000003');
      expect(catalog.queries.last.search, '6281000000003');
      await tester.tap(_addButton('قفازات'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quantity-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.text('الفاتورة'));
      await tester.pumpAndSettle();
      expect(find.text('أدوية وطنية'), findsOneWidget);
      expect(find.text('أدوية أجنبية'), findsOneWidget);
      expect(find.text('إكسسوارات'), findsOneWidget);
      for (var step = 0; step < 3; step++) {
        await tester.tap(find.byKey(const Key('invoice-increase-1')));
        await tester.pumpAndSettle();
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('invoice-quantities-1')),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('invoice-quantities-1')),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );
      final IconButton increase = tester.widget<IconButton>(
        find.byKey(const Key('invoice-increase-1')),
      );
      expect(increase.onPressed, isNull);
      await tester.tap(find.byKey(const Key('invoice-review')));
      await tester.pumpAndSettle();
      expect(find.text('لا يمكن تعديل الطلب بعد الإرسال'), findsOneWidget);
      await tester.tap(find.byKey(const Key('invoice-submit')));
      await tester.pumpAndSettle();
      expect(invoices.submitCount, 1);
      expect(invoices.stored.isEmpty, isTrue);
      expect(_paidQuantities(invoices.submitted!), {1: 4, 2: 1, 3: 1});
      expect(find.text('رقم الطلب 30'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('invoice-status-31'))).data,
        'قيد المراجعة',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('invoice-status-32'))).data,
        'قيد المراجعة',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('invoice-status-33'))).data,
        'قيد المراجعة',
      );
      await tester.tap(find.text('الطلبات'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('order-row-30')), findsOneWidget);
      await tester.tap(find.byKey(const Key('order-row-30')));
      await tester.pumpAndSettle();
      expect(find.textContaining('جاهز للتوصيل'), findsOneWidget);
      expect(find.text('موافق عليها'), findsOneWidget);
      expect(find.text('مرفوضة'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('order-invoice-32')));
      await tester.tap(find.byKey(const Key('order-invoice-32')));
      await tester.pumpAndSettle();
      expect(find.text('نفد المخزون'), findsOneWidget);
      expect(find.text('اتصل لاحقاً'), findsOneWidget);
      expect(find.text('الكمية المدفوعة'), findsOneWidget);
      expect(find.text('العدد المجاني'), findsOneWidget);
      expect(find.text('المجموع الكلي'), findsOneWidget);
      expect(find.text('0'), findsWidgets);
      expect(find.text('4242'), findsNothing);
      expect(find.text('تعديل'), findsNothing);
      expect(find.text('إلغاء'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byKey(const Key('catalog-search')), query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

Finder _addButton(String name) {
  return find.descendant(
    of: find.ancestor(
      of: find.text(name),
      matching: find.byType(CatalogProductRow),
    ),
    matching: find.byKey(const Key('catalog-add')),
  );
}

Map<int, int> _paidQuantities(WorkingInvoice invoice) {
  return {
    for (final WorkingInvoiceLine line in invoice.lines)
      line.product.id: line.paidQuantity,
  };
}

class _PathHost extends StatelessWidget {
  const _PathHost({
    required this.authBloc,
    required this.catalogBloc,
    required this.invoiceBloc,
    required this.ordersBloc,
  });

  final AuthBloc authBloc;
  final CatalogBloc catalogBloc;
  final InvoiceBloc invoiceBloc;
  final OrdersBloc ordersBloc;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<CatalogBloc>.value(value: catalogBloc),
        BlocProvider<InvoiceBloc>.value(value: invoiceBloc),
        BlocProvider<OrdersBloc>.value(value: ordersBloc),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (BuildContext context, Widget? child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const _PathSession(),
      ),
    );
  }
}

class _PathSession extends StatefulWidget {
  const _PathSession();

  @override
  State<_PathSession> createState() => _PathSessionState();
}

class _PathSessionState extends State<_PathSession> {
  int? _startedFor;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (BuildContext context, AuthState state) {
        final PharmacyProfile? pharmacy = _pharmacyOf(state);
        if (pharmacy == null || _startedFor == pharmacy.id) {
          return;
        }
        _startedFor = pharmacy.id;
        context.read<InvoiceBloc>().add(InvoiceStarted(pharmacy.id));
        context.read<OrdersBloc>().add(const OrdersStarted());
      },
      builder: (BuildContext context, AuthState state) {
        final PharmacyProfile? pharmacy = _pharmacyOf(state);
        if (pharmacy == null) {
          return const SignInPage();
        }
        return _PathShell(pharmacy: pharmacy);
      },
    );
  }

  PharmacyProfile? _pharmacyOf(AuthState state) {
    if (state is Authenticated) {
      return state.pharmacy;
    }
    if (state is AuthSubmitting) {
      return state.pharmacy;
    }
    return null;
  }
}

class _PathShell extends StatelessWidget {
  const _PathShell({required this.pharmacy});

  final PharmacyProfile pharmacy;

  @override
  Widget build(BuildContext context) {
    final int lineCount = context.select<InvoiceBloc, int>(
      (InvoiceBloc bloc) => bloc.state.lineCount,
    );
    return BlocListener<InvoiceBloc, InvoiceState>(
      listenWhen: (InvoiceState previous, InvoiceState current) {
        return current.notice != null && current.notice != previous.notice;
      },
      listener: (BuildContext context, InvoiceState state) {
        final String? notice = state.notice;
        if (notice == null) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(notice)));
        context.read<InvoiceBloc>().add(const InvoiceNoticeConsumed());
      },
      child: AppShell(pharmacy: pharmacy, invoiceLineCount: lineCount),
    );
  }
}

AuthBloc _authBloc(_MemoryAuth auth) {
  return AuthBloc(
    SignInUseCase(auth),
    SignOutUseCase(auth),
    ReadCurrentPharmacyUseCase(auth),
    SessionSignals(),
  );
}

CatalogBloc _catalogBloc(_MemoryCatalog catalog) {
  return CatalogBloc(
    SearchCatalogUseCase(catalog),
    ReadCatalogProductUseCase(catalog),
  );
}

InvoiceBloc _invoiceBloc(_MemoryInvoice invoices) {
  return InvoiceBloc(
    LoadWorkingInvoiceUseCase(invoices),
    AddInvoiceLineUseCase(invoices),
    ChangePaidQuantityUseCase(invoices),
    RemoveInvoiceLineUseCase(invoices),
    SubmitInvoiceUseCase(invoices),
    LoadOrderMinimumUseCase(invoices),
  );
}

OrdersBloc _ordersBloc(_MemoryOrders orders) {
  return OrdersBloc(
    ListOrdersUseCase(orders),
    ReadOrderUseCase(orders),
    ListMostRequestedUseCase(orders),
  );
}

const PharmacyProfile _pharmacy = PharmacyProfile(
  id: 7,
  name: 'صيدلية النور',
  mobileNumber: '0999110001',
  address: 'حمص',
  status: 'ACTIVE',
);

class _MemoryAuth implements AuthRepository {
  int signInCount = 0;
  String? mobile;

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
    signInCount += 1;
    mobile = mobileNumber;
    if (mobileNumber != _pharmacy.mobileNumber || password != 'secret12') {
      return const Left(
        UnauthenticatedFailure('رقم الموبايل أو كلمة المرور غير صحيحة'),
      );
    }
    return const Right(_pharmacy);
  }

  @override
  Future<Either<Failure, void>> signOut() async => const Right(null);
}

class _CatalogQuery {
  const _CatalogQuery({required this.search, required this.category});

  final String? search;
  final ProductCategory? category;
}

class _MemoryCatalog implements CatalogRepository {
  _MemoryCatalog(this.products);

  final List<CatalogProduct> products;
  final List<_CatalogQuery> queries = [];

  @override
  Future<Either<Failure, CatalogProductPage>> search({
    required int limit,
    required int offset,
    String? search,
    ProductCategory? category,
  }) async {
    queries.add(_CatalogQuery(search: search, category: category));
    final List<CatalogProduct> matched = [
      for (final CatalogProduct product in products)
        if (_matches(product, search, category)) product,
    ];
    return Right(
      CatalogProductPage(
        items: matched.skip(offset).take(limit).toList(),
        total: matched.length,
        limit: limit,
        offset: offset,
      ),
    );
  }

  @override
  Future<Either<Failure, CatalogProduct>> readProduct(int id) async {
    for (final CatalogProduct product in products) {
      if (product.id == id) {
        return Right(product);
      }
    }
    return const Left(ServerFailure('تعذر إكمال الطلب'));
  }

  bool _matches(
    CatalogProduct product,
    String? search,
    ProductCategory? category,
  ) {
    if (category != null && product.category != category) {
      return false;
    }
    if (search == null || search.isEmpty) {
      return true;
    }
    return product.name.contains(search) || product.barcode.contains(search);
  }
}

class _MemoryOrders implements OrderRepository {
  PharmacyOrder? published;

  @override
  Future<Either<Failure, List<PharmacyOrder>>> listOrders() async {
    final PharmacyOrder? order = published;
    if (order == null) {
      return const Right([]);
    }
    return Right([order]);
  }

  @override
  Future<Either<Failure, PharmacyOrder>> readOrder(int id) async {
    final PharmacyOrder? order = published;
    if (order == null || order.id != id) {
      return const Left(ServerFailure('تعذر إكمال الطلب'));
    }
    return Right(order);
  }

  @override
  Future<Either<Failure, MostRequestedPage>> listMostRequested({
    required int limit,
    required int offset,
  }) async {
    return const Right(MostRequestedPage.empty());
  }
}

class _MemoryInvoice implements InvoiceRepository {
  _MemoryInvoice(this._orders);

  final _MemoryOrders _orders;
  WorkingInvoice stored = const WorkingInvoice.empty();
  WorkingInvoice? submitted;
  int submitCount = 0;

  @override
  Future<Either<Failure, WorkingInvoice>> read(int pharmacyId) async {
    return Right(stored);
  }

  @override
  Future<Either<Failure, WorkingInvoice>> save(
    int pharmacyId,
    WorkingInvoice invoice,
  ) async {
    stored = invoice;
    return Right(invoice);
  }

  @override
  Future<Either<Failure, SubmittedOrder>> submit(WorkingInvoice invoice) async {
    submitCount += 1;
    submitted = invoice;
    if (invoice.groups.length != 3) {
      return const Left(ServerFailure('تعذر إكمال الطلب'));
    }
    final DateTime now = DateTime.now();
    _orders.published = _order(invoice, now, reviewed: true);
    return Right(_created(invoice, now));
  }

  @override
  Future<Either<Failure, OrderMinimum>> readMinimum() async {
    return const Right(
      OrderMinimum(minimumSyp: '0.00', minimumUsd: '0.00'),
    );
  }
}

const int _orderId = 30;

SubmittedOrder _created(WorkingInvoice invoice, DateTime now) {
  final List<PharmacyInvoice> invoices = _invoices(
    invoice,
    now,
    reviewed: false,
  );
  return SubmittedOrder(
    id: _orderId,
    status: 'PENDING',
    invoiceCount: invoices.length,
    totals: invoice.totals,
    invoices: [
      for (final PharmacyInvoice item in invoices)
        SubmittedInvoice(
          id: item.id,
          category: item.category,
          status: item.status,
          totals: item.totals,
        ),
    ],
    createdAt: DateTime.utc(2026, 11, 13),
  );
}

PharmacyOrder _order(
  WorkingInvoice invoice,
  DateTime now, {
  required bool reviewed,
}) {
  final List<PharmacyInvoice> invoices = _invoices(
    invoice,
    now,
    reviewed: reviewed,
  );
  return PharmacyOrder(
    id: _orderId,
    pharmacyId: _pharmacy.id,
    pharmacyName: _pharmacy.name,
    status: reviewed ? 'READY' : 'PENDING',
    invoiceCount: invoices.length,
    totals: invoice.totals,
    invoices: invoices,
    createdAt: DateTime.utc(2026, 11, 13),
  );
}

List<PharmacyInvoice> _invoices(
  WorkingInvoice invoice,
  DateTime now, {
  required bool reviewed,
}) {
  return [
    for (final WorkingInvoiceGroup group in invoice.groups)
      PharmacyInvoice(
        id: _invoiceId(group.category),
        orderId: _orderId,
        category: group.category,
        status: _status(group.category, reviewed: reviewed),
        rejectionReasonLabel:
            reviewed && group.category == ProductCategory.foreignMedicine
            ? 'نفد المخزون'
            : null,
        customReason:
            reviewed && group.category == ProductCategory.foreignMedicine
            ? 'اتصل لاحقاً'
            : null,
        totals: _groupTotals(group),
        items: [
          for (final WorkingInvoiceLine line in group.lines)
            _snapshot(line, now),
        ],
        createdAt: DateTime.utc(2026, 11, 13),
      ),
  ];
}

List<InvoiceMoneyTotal> _groupTotals(WorkingInvoiceGroup group) {
  return [
    for (final InvoiceCurrency currency in InvoiceCurrency.values)
      if (group.lines.any(
        (WorkingInvoiceLine line) => line.product.invoiceCurrency == currency,
      ))
        InvoiceMoneyTotal(
          currency: currency,
          amount: MoneyAmount.sum([
            for (final WorkingInvoiceLine line in group.lines)
              if (line.product.invoiceCurrency == currency) line.lineAmount,
          ]),
        ),
  ];
}

PharmacyInvoiceItem _snapshot(WorkingInvoiceLine line, DateTime now) {
  return PharmacyInvoiceItem(
    id: line.product.id,
    productId: line.product.id,
    productName: line.product.name,
    barcode: line.product.barcode,
    paidQuantity: line.paidQuantity,
    freeQuantity: line.freeQuantityAt(now),
    totalQuantity: line.totalQuantityAt(now),
    unitPrice: line.product.pharmacyUnitPrice,
    consumerUnitPrice: line.product.consumerUnitPrice,
    currency: line.product.invoiceCurrency,
    lineAmount: line.lineAmount,
    primaryWarehouseId: 4242,
    offerPaidUnits: line.product.offerPaidUnits,
    offerFreeUnits: line.product.offerFreeUnits,
  );
}

int _invoiceId(ProductCategory category) {
  return switch (category) {
    ProductCategory.nationalMedicine => 31,
    ProductCategory.foreignMedicine => 32,
    ProductCategory.accessory => 33,
  };
}

String _status(ProductCategory category, {required bool reviewed}) {
  if (!reviewed) {
    return 'PENDING';
  }
  return switch (category) {
    ProductCategory.nationalMedicine => 'APPROVED',
    ProductCategory.foreignMedicine => 'REJECTED',
    ProductCategory.accessory => 'PENDING',
  };
}

List<CatalogProduct> _products() {
  return [
    _product(
      id: 1,
      name: 'باراسيتامول 500',
      barcode: '6281000000001',
      category: ProductCategory.nationalMedicine,
      currency: InvoiceCurrency.syp,
      price: '15000.00',
      maximum: 4,
      offer: true,
    ),
    _product(
      id: 2,
      name: 'أموكسيسيلين أجنبي',
      barcode: '6281000000002',
      category: ProductCategory.foreignMedicine,
      currency: InvoiceCurrency.usd,
      price: '8.50',
    ),
    _product(
      id: 3,
      name: 'قفازات',
      barcode: '6281000000003',
      category: ProductCategory.accessory,
      currency: InvoiceCurrency.syp,
      price: '2000.00',
    ),
    _product(
      id: 4,
      name: 'أموكسيسيلين موقوف',
      barcode: '6281000000004',
      category: ProductCategory.nationalMedicine,
      currency: InvoiceCurrency.syp,
      price: '9000.00',
      availability: ProductAvailability.unavailable,
    ),
  ];
}

CatalogProduct _product({
  required int id,
  required String name,
  required String barcode,
  required ProductCategory category,
  required InvoiceCurrency currency,
  required String price,
  int maximum = 20,
  bool offer = false,
  ProductAvailability availability = ProductAvailability.available,
}) {
  return CatalogProduct(
    id: id,
    name: name,
    barcode: barcode,
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Ingredient',
    imageUrl: null,
    category: category,
    availability: availability,
    status: ProductStatus.active,
    invoiceCurrency: currency,
    pharmacyUnitPrice: price,
    consumerUnitPrice: price,
    minimumOrderQuantity: 1,
    maximumOrderQuantity: maximum,
    availableQuantity: 100,
    limitedQuantity: false,
    offerActive: offer,
    offerPaidUnits: offer ? 4 : null,
    offerFreeUnits: offer ? 1 : null,
    offerStartsAt: offer ? DateTime.utc(2020, 1, 1) : null,
    offerEndsAt: offer ? DateTime.utc(2030, 1, 1) : null,
  );
}
