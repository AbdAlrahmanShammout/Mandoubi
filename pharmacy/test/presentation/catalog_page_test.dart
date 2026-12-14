import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/catalog_repository.dart';
import 'package:pharmacy/domain/usecase/catalog/read_catalog_product_use_case.dart';
import 'package:pharmacy/domain/usecase/catalog/search_catalog_use_case.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_bloc.dart';
import 'package:pharmacy/presentation/features/catalog/pages/catalog_page.dart';

void main() {
  testWidgets('unavailable products stay listed and cannot be added', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _FakeCatalogRepository repository = _FakeCatalogRepository(
      page: CatalogProductPage(
        items: [_sample(id: 7, availability: ProductAvailability.unavailable)],
        total: 1,
        limit: 20,
        offset: 0,
      ),
    );
    CatalogProduct? added;
    await _pumpCatalog(
      tester,
      repository,
      onAdd: (CatalogProduct product) => added = product,
    );
    await tester.tap(find.text('أدوية وطنية'));
    await tester.pumpAndSettle();
    expect(find.text('باراسيتامول 500'), findsOneWidget);
    expect(find.text('هذا المنتج غير متاح'), findsOneWidget);
    expect(find.byKey(const Key('catalog-add')), findsNothing);
    expect(added, isNull);
    expect(repository.category, ProductCategory.nationalMedicine);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an available product can be added from its detail', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final CatalogProduct product = _sample();
    final _FakeCatalogRepository repository = _FakeCatalogRepository(
      page: CatalogProductPage(
        items: [product],
        total: 1,
        limit: 20,
        offset: 0,
      ),
    );
    CatalogProduct? added;
    await _pumpCatalog(
      tester,
      repository,
      onAdd: (CatalogProduct value) => added = value,
    );
    await tester.enterText(find.byKey(const Key('catalog-search')), 'بارا');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(repository.searchText, 'بارا');
    await tester.tap(find.text('باراسيتامول 500'));
    await tester.pumpAndSettle();
    expect(find.text('15,000 ل.س'), findsWidgets);
    expect(find.text('إضافة 4 إلى الفاتورة'), findsOneWidget);
    expect(find.text('4 مدفوع و 1 مجاني'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog-add')));
    await tester.pump();
    expect(added?.id, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty server page keeps the query visible', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _FakeCatalogRepository repository = _FakeCatalogRepository(
      page: const CatalogProductPage(items: [], total: 0, limit: 20, offset: 0),
    );
    await _pumpCatalog(tester, repository, onAdd: (_) {});
    await tester.enterText(find.byKey(const Key('catalog-search')), 'قفازات');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('قفازات'), findsWidgets);
    expect(find.byKey(const Key('catalog-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a scanned barcode opens the matching product', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _FakeCatalogRepository repository = _FakeCatalogRepository(
      page: CatalogProductPage(
        items: [_sample()],
        total: 1,
        limit: 20,
        offset: 0,
      ),
    );
    await _pumpCatalog(
      tester,
      repository,
      onAdd: (_) {},
      scanBarcode: (_) async => '6281000000001',
    );
    await tester.tap(find.byKey(const Key('catalog-scan')));
    await tester.pumpAndSettle();
    expect(repository.searchText, '6281000000001');
    expect(find.text('ابن الهيثم · Paracetamol'), findsOneWidget);
    expect(find.text('6281000000001'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a scan that does not match stays on the results', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _FakeCatalogRepository repository = _FakeCatalogRepository(
      page: CatalogProductPage(
        items: [_sample()],
        total: 1,
        limit: 20,
        offset: 0,
      ),
    );
    await _pumpCatalog(
      tester,
      repository,
      onAdd: (_) {},
      scanBarcode: (_) async => '000',
    );
    await tester.tap(find.byKey(const Key('catalog-scan')));
    await tester.pumpAndSettle();
    expect(repository.searchText, '000');
    expect(find.text('نتائج البحث'), findsOneWidget);
    expect(find.text('ابن الهيثم · Paracetamol'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a product already on the invoice can be removed from the card and the detail',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final _FakeCatalogRepository repository = _FakeCatalogRepository(
        page: CatalogProductPage(
          items: [_sample()],
          total: 1,
          limit: 20,
          offset: 0,
        ),
      );
      final List<int> removed = <int>[];
      await _pumpCatalog(
        tester,
        repository,
        onAdd: (_) {},
        quantityOf: (int productId) => productId == 4 ? 4 : 0,
        onRemove: (CatalogProduct product) => removed.add(product.id),
      );
      await tester.tap(find.text('أدوية وطنية'));
      await tester.pumpAndSettle();
      expect(find.text('إزالة'), findsOneWidget);
      await tester.tap(find.byKey(const Key('catalog-remove')));
      await tester.pump();
      expect(removed, <int>[4]);
      await tester.tap(find.text('باراسيتامول 500'));
      await tester.pumpAndSettle();
      final Finder detailRemove = find.text('إزالة من الفاتورة');
      expect(detailRemove, findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(detailRemove);
      await tester.pump();
      expect(removed, <int>[4, 4]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a cart quantity on an offer shows paid and free units', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final _FakeCatalogRepository repository = _FakeCatalogRepository(
      page: CatalogProductPage(
        items: [_sample()],
        total: 1,
        limit: 20,
        offset: 0,
      ),
    );
    await _pumpCatalog(
      tester,
      repository,
      onAdd: (_) {},
      quantityOf: (int productId) => productId == 4 ? 15 : 0,
    );
    await tester.enterText(find.byKey(const Key('catalog-search')), 'بارا');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('باراسيتامول 500'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('15 مدفوع و 3 مجاني'), findsOneWidget);
    expect(find.text('في الفاتورة · 15 مدفوع و 3 مجاني'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpCatalog(
  WidgetTester tester,
  _FakeCatalogRepository repository, {
  required ValueChanged<CatalogProduct> onAdd,
  ValueChanged<CatalogProduct>? onRemove,
  int Function(int productId)? quantityOf,
  CatalogBarcodeScan? scanBarcode,
}) {
  final CatalogBloc bloc = CatalogBloc(
    SearchCatalogUseCase(repository),
    ReadCatalogProductUseCase(repository),
  );
  addTearDown(bloc.close);
  return tester.pumpWidget(
    BlocProvider<CatalogBloc>.value(
      value: bloc,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: CatalogPage(
              onAdd: onAdd,
              onRemove: onRemove,
              quantityOf: quantityOf,
              scanBarcode: scanBarcode,
            ),
          ),
        ),
      ),
    ),
  );
}

CatalogProduct _sample({
  int id = 4,
  ProductAvailability availability = ProductAvailability.available,
}) {
  return CatalogProduct(
    id: id,
    name: 'باراسيتامول 500',
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: ProductCategory.nationalMedicine,
    availability: availability,
    status: ProductStatus.active,
    invoiceCurrency: InvoiceCurrency.syp,
    pharmacyUnitPrice: '15000.00',
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: 20,
    availableQuantity: 16,
    limitedQuantity: true,
    offerActive: true,
    offerPaidUnits: 4,
    offerFreeUnits: 1,
    offerStartsAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
    offerEndsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
  );
}

class _FakeCatalogRepository implements CatalogRepository {
  _FakeCatalogRepository({required this.page});

  final CatalogProductPage page;
  String? searchText;
  ProductCategory? category;

  @override
  Future<Either<Failure, CatalogProductPage>> search({
    required int limit,
    required int offset,
    String? search,
    ProductCategory? category,
  }) async {
    searchText = search;
    this.category = category;
    return Right(page);
  }

  @override
  Future<Either<Failure, CatalogProduct>> readProduct(int id) async {
    return Right(page.items.firstWhere((CatalogProduct item) => item.id == id));
  }
}
