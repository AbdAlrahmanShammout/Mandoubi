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
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/invoice_repository.dart';
import 'package:pharmacy/domain/usecase/invoice/add_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/change_paid_quantity_use_case.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/usecase/invoice/load_order_minimum_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/load_working_invoice_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/remove_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/submit_invoice_use_case.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/pages/invoice_page.dart';

void main() {
  testWidgets(
    'review shows paid, free, and final quantity then the split order',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final _MemoryInvoiceRepository repository = _MemoryInvoiceRepository(
        nextSubmit: Right(_order()),
      );
      final InvoiceBloc bloc = _bloc(repository);
      addTearDown(bloc.close);
      await _pump(tester, bloc);
      bloc
        ..add(InvoiceLineAdded(_product(offer: true)))
        ..add(
          InvoiceLineAdded(
            _product(
              id: 2,
              name: 'قفازات',
              category: ProductCategory.accessory,
              currency: InvoiceCurrency.usd,
              pharmacyUnitPrice: '10.00',
            ),
          ),
        );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invoice-category-tabs')), findsOneWidget);
      expect(find.text('الكمية المدفوعة'), findsOneWidget);
      expect(find.text('العدد المجاني'), findsOneWidget);
      expect(find.text('المجموع الكلي'), findsOneWidget);
      expect(find.text('باراسيتامول 500'), findsOneWidget);
      expect(find.text('عرض: اشترِ 4 واحصل على 1 مجاناً'), findsOneWidget);
      await tester.tap(find.text('إكسسوارات'));
      await tester.pumpAndSettle();
      expect(find.text('قفازات'), findsOneWidget);
      expect(find.text('باراسيتامول 500'), findsNothing);
      await tester.tap(find.text('أدوية أجنبية'));
      await tester.pumpAndSettle();
      expect(
        find.text('لا توجد منتجات في هذه الفئة'),
        findsOneWidget,
      );
      await tester.tap(find.text('أدوية وطنية'));
      await tester.pumpAndSettle();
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
      expect(find.byKey(const Key('invoice-total-SYP')), findsOneWidget);
      expect(find.byKey(const Key('invoice-total-USD')), findsOneWidget);
      await tester.tap(find.byKey(const Key('invoice-review')));
      await tester.pumpAndSettle();
      expect(find.text('لا يمكن تعديل الطلب بعد الإرسال'), findsOneWidget);
      await tester.tap(find.byKey(const Key('invoice-submit')));
      await tester.pumpAndSettle();
      expect(repository.submitCount, 1);
      expect(
        repository.submitted?.lines.map((line) => line.paidQuantity).toList(),
        [4, 1],
      );
      expect(repository.stored.isEmpty, isTrue);
      expect(find.text('رقم الطلب 12'), findsOneWidget);
      expect(find.text('أدوية وطنية'), findsOneWidget);
      expect(find.text('إكسسوارات'), findsOneWidget);
      expect(find.text('قيد المراجعة'), findsWidgets);
      expect(find.byKey(const Key('invoice-line-1')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a failed submit stays on review and keeps the lines', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _MemoryInvoiceRepository repository = _MemoryInvoiceRepository(
      nextSubmit: const Left(ServerFailure('هذا المنتج غير متاح للطلب')),
    );
    final InvoiceBloc bloc = _bloc(repository);
    addTearDown(bloc.close);
    await _pump(tester, bloc);
    bloc.add(InvoiceLineAdded(_product()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('invoice-review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('invoice-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice-error')), findsOneWidget);
    expect(find.text('هذا المنتج غير متاح للطلب'), findsOneWidget);
    expect(find.text('باراسيتامول 500'), findsOneWidget);
    expect(repository.stored.lineCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('submit stays disabled when paid plus free exceeds stock', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final InvoiceBloc bloc = _bloc(
      _MemoryInvoiceRepository(nextSubmit: Right(_order())),
    );
    addTearDown(bloc.close);
    await _pump(tester, bloc);
    bloc.add(
      InvoiceLineAdded(
        _product(offer: true, availableQuantity: 3, maximumOrderQuantity: 4),
      ),
    );
    await tester.pumpAndSettle();
    for (var step = 0; step < 3; step++) {
      await tester.tap(find.byKey(const Key('invoice-increase-1')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('invoice-stock-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('invoice-review')));
    await tester.pumpAndSettle();
    final FilledButton submit = tester.widget<FilledButton>(
      find.byKey(const Key('invoice-submit')),
    );
    expect(submit.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, InvoiceBloc bloc) async {
  bloc.add(const InvoiceStarted(7));
  await tester.pumpWidget(
    BlocProvider<InvoiceBloc>.value(
      value: bloc,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: InvoicePage()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

InvoiceBloc _bloc(_MemoryInvoiceRepository repository) {
  return InvoiceBloc(
    LoadWorkingInvoiceUseCase(repository),
    AddInvoiceLineUseCase(repository),
    ChangePaidQuantityUseCase(repository),
    RemoveInvoiceLineUseCase(repository),
    SubmitInvoiceUseCase(repository),
    LoadOrderMinimumUseCase(repository),
  );
}

SubmittedOrder _order() {
  return SubmittedOrder(
    id: 12,
    status: 'PENDING',
    invoiceCount: 2,
    totals: const [
      InvoiceMoneyTotal(currency: InvoiceCurrency.syp, amount: '60000.00'),
      InvoiceMoneyTotal(currency: InvoiceCurrency.usd, amount: '10.00'),
    ],
    invoices: const [
      SubmittedInvoice(
        id: 3,
        category: ProductCategory.nationalMedicine,
        status: 'PENDING',
        totals: [
          InvoiceMoneyTotal(currency: InvoiceCurrency.syp, amount: '60000.00'),
        ],
      ),
      SubmittedInvoice(
        id: 4,
        category: ProductCategory.accessory,
        status: 'PENDING',
        totals: [
          InvoiceMoneyTotal(currency: InvoiceCurrency.usd, amount: '10.00'),
        ],
      ),
    ],
    createdAt: DateTime.utc(2026, 11, 13),
  );
}

CatalogProduct _product({
  int id = 1,
  String name = 'باراسيتامول 500',
  ProductCategory category = ProductCategory.nationalMedicine,
  InvoiceCurrency currency = InvoiceCurrency.syp,
  String pharmacyUnitPrice = '15000.00',
  int availableQuantity = 100,
  int maximumOrderQuantity = 20,
  bool offer = false,
}) {
  return CatalogProduct(
    id: id,
    name: name,
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: category,
    availability: ProductAvailability.available,
    status: ProductStatus.active,
    invoiceCurrency: currency,
    pharmacyUnitPrice: pharmacyUnitPrice,
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: maximumOrderQuantity,
    availableQuantity: availableQuantity,
    limitedQuantity: false,
    offerActive: offer,
    offerPaidUnits: offer ? 4 : null,
    offerFreeUnits: offer ? 1 : null,
    offerStartsAt: offer ? DateTime.utc(2020, 1, 1) : null,
    offerEndsAt: offer ? DateTime.utc(2030, 1, 1) : null,
  );
}

class _MemoryInvoiceRepository implements InvoiceRepository {
  _MemoryInvoiceRepository({required this.nextSubmit});

  WorkingInvoice stored = const WorkingInvoice.empty();
  final Either<Failure, SubmittedOrder> nextSubmit;
  int submitCount = 0;
  WorkingInvoice? submitted;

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
    return nextSubmit;
  }

  @override
  Future<Either<Failure, OrderMinimum>> readMinimum() async {
    return const Right(
      OrderMinimum(minimumSyp: '0.00', minimumUsd: '0.00'),
    );
  }
}
