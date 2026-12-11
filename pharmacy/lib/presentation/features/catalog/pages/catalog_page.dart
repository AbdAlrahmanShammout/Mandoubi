import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_bloc.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_event.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_state.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/pages/barcode_scanner_page.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_detail.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_row.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/quantity_sheet.dart';

/// Opens the camera and returns the scanned barcode, or nothing if cancelled.
typedef CatalogBarcodeScan = Future<String?> Function(BuildContext context);

/// Sets one product's paid quantity on the device invoice.
typedef CatalogQuantityAdd = void Function(CatalogProduct product, int quantity);

/// Products tab: categories, server search, and product detail.
class CatalogPage extends StatefulWidget {
  const CatalogPage({
    this.onAdd,
    this.onSetQuantity,
    this.onRemove,
    this.quantityOf,
    this.scanBarcode,
    super.key,
  });

  /// Called when an orderable product is added. Unavailable products never call it.
  final ValueChanged<CatalogProduct>? onAdd;

  /// Sets the paid quantity from the product detail control.
  final CatalogQuantityAdd? onSetQuantity;

  /// Removes the product from the working invoice.
  final ValueChanged<CatalogProduct>? onRemove;

  /// Paid quantity already stored for a product, or zero when it is absent.
  final int Function(int productId)? quantityOf;

  /// Camera scan. Tests pass a fake; the products tab uses the device camera.
  final CatalogBarcodeScan? scanBarcode;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  String? _scannedBarcode;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CatalogBloc, CatalogState>(
      listenWhen: (CatalogState previous, CatalogState current) =>
          _scannedBarcode != null && previous.isLoading && !current.isLoading,
      listener: _openScannedProduct,
      child: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (BuildContext context, CatalogState state) {
          return PopScope(
            canPop: state.surface == CatalogSurface.browse,
            onPopInvokedWithResult: (bool didPop, Object? result) {
              if (!didPop) {
                context.read<CatalogBloc>().add(const CatalogStepBack());
              }
            },
            child: switch (state.surface) {
              CatalogSurface.browse => _CatalogBrowse(
                controller: _searchController,
                onSearch: () => _search(context, category: null),
                onScan: () => _scan(context),
                onCategory: (ProductCategory category) =>
                    _search(context, category: category),
              ),
              CatalogSurface.results => _CatalogResults(
                state: state,
                onAdd: widget.onAdd == null && widget.onSetQuantity == null
                    ? null
                    : (CatalogProduct product) =>
                          _addFromList(context, product),
                onRemove: widget.onRemove,
                quantityOf: widget.quantityOf,
                onBack: () =>
                    context.read<CatalogBloc>().add(const CatalogStepBack()),
                onOpen: (int id) =>
                    context.read<CatalogBloc>().add(CatalogProductOpened(id)),
                onPage: (int offset) => context.read<CatalogBloc>().add(
                  CatalogSearchRequested(
                    search: state.search,
                    category: state.category,
                    offset: offset,
                  ),
                ),
              ),
              CatalogSurface.detail => _CatalogDetailBody(
                state: state,
                onAdd: widget.onAdd,
                onSetQuantity: widget.onSetQuantity,
                onRemove: widget.onRemove,
                quantityOf: widget.quantityOf,
                onBack: () =>
                    context.read<CatalogBloc>().add(const CatalogStepBack()),
              ),
            },
          );
        },
      ),
    );
  }

  Future<void> _addFromList(BuildContext context, CatalogProduct product) async {
    final CatalogQuantityAdd? onSetQuantity = widget.onSetQuantity;
    if (onSetQuantity == null) {
      widget.onAdd?.call(product);
      return;
    }
    final int current = widget.quantityOf?.call(product.id) ?? 0;
    final int? picked = await showQuantitySheet(
      context: context,
      product: product,
      initialQuantity: current,
    );
    if (picked != null) {
      onSetQuantity(product, picked);
    }
  }

  void _search(BuildContext context, {required ProductCategory? category}) {
    _scannedBarcode = null;
    context.read<CatalogBloc>().add(
      CatalogSearchRequested(
        search: _searchController.text,
        category: category,
      ),
    );
  }

  Future<void> _scan(BuildContext context) async {
    final CatalogBarcodeScan scan =
        widget.scanBarcode ?? BarcodeScannerPage.open;
    final String? raw = await scan(context);
    if (!context.mounted) {
      return;
    }
    final String barcode = raw?.trim() ?? '';
    if (barcode.isEmpty) {
      return;
    }
    _searchController.text = barcode;
    _scannedBarcode = barcode;
    context.read<CatalogBloc>().add(CatalogSearchRequested(search: barcode));
  }

  void _openScannedProduct(BuildContext context, CatalogState state) {
    final String? barcode = _scannedBarcode;
    _scannedBarcode = null;
    if (barcode == null ||
        state.error != null ||
        state.surface != CatalogSurface.results) {
      return;
    }
    final List<CatalogProduct> matches = [
      for (final CatalogProduct product
          in state.page?.items ?? const <CatalogProduct>[])
        if (product.barcode.trim() == barcode) product,
    ];
    if (matches.length != 1) {
      return;
    }
    context.read<CatalogBloc>().add(CatalogProductOpened(matches.single.id));
  }
}

class _CatalogBrowse extends StatelessWidget {
  const _CatalogBrowse({
    required this.controller,
    required this.onSearch,
    required this.onScan,
    required this.onCategory,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onScan;
  final ValueChanged<ProductCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        TextField(
          key: const Key('catalog-search'),
          controller: controller,
          style: AppTypeScale.fieldStyle,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
          decoration: InputDecoration(
            hintText: 'ابحث باسم المنتج أو الباركود',
            prefixIcon: const Icon(Icons.search, size: AppSpacing.icon),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const Key('catalog-scan'),
                  tooltip: 'مسح الباركود',
                  onPressed: onScan,
                  icon: const Icon(Icons.qr_code_scanner, size: 20),
                ),
                IconButton(
                  tooltip: 'بحث',
                  onPressed: onSearch,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'اكتب الاسم أو الباركود، أو امسحه بالكاميرا.',
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        for (final ProductCategory category in ProductCategory.values) ...[
          _CategoryButton(
            category: category,
            onPressed: () => onCategory(category),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.category, required this.onPressed});

  final ProductCategory category;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(category);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: PharmacySurfaces.card(accent: accent),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: PharmacySurfaces.soft(category),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PharmacySurfaces.icon(category),
                  size: 22,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      CatalogLabels.category(category),
                      style: AppTypeScale.sectionTitleStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CatalogLabels.categoryNote(category),
                      style: AppTypeScale.captionStyle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward, size: 18, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogResults extends StatelessWidget {
  const _CatalogResults({
    required this.state,
    required this.onBack,
    required this.onOpen,
    required this.onPage,
    this.onAdd,
    this.onRemove,
    this.quantityOf,
  });

  final CatalogState state;
  final VoidCallback onBack;
  final ValueChanged<int> onOpen;
  final ValueChanged<int> onPage;
  final ValueChanged<CatalogProduct>? onAdd;
  final ValueChanged<CatalogProduct>? onRemove;
  final int Function(int productId)? quantityOf;

  @override
  Widget build(BuildContext context) {
    final CatalogProductPage? page = state.page;
    final String title = state.category == null
        ? 'نتائج البحث'
        : CatalogLabels.category(state.category!);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshCatalog(context),
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('التصنيفات', style: AppTypeScale.labelStyle),
          ),
        ),
        Text(title, style: AppTypeScale.pageTitleStyle),
        if (state.search.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            state.search,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (state.isLoading && page == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.error != null && (page == null || page.items.isEmpty))
          Text(
            state.error!,
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
          )
        else if (page == null || page.items.isEmpty)
          Text(
            'لا توجد منتجات مطابقة',
            key: const Key('catalog-empty'),
            style: AppTypeScale.bodyStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else ...[
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                state.error!,
                style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
              ),
            ),
          Text(
            '${page.total} منتج',
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          for (final CatalogProduct product in page.items) ...[
            CatalogProductRow(
              product: product,
              onOpen: () => onOpen(product.id),
              addedQuantity: quantityOf?.call(product.id) ?? 0,
              onAdd: product.canOrder && onAdd != null
                  ? () => onAdd!(product)
                  : null,
              onRemove: onRemove == null
                  ? null
                  : () => onRemove!(product),
            ),
            const SizedBox(height: 8),
          ],
          _CatalogPager(page: page, onPage: onPage),
        ],
      ],
      ),
    );
  }
}

Future<void> _refreshCatalog(BuildContext context) {
  final Completer<void> done = Completer<void>();
  context.read<CatalogBloc>().add(CatalogRefreshRequested(done));
  return done.future;
}

class _CatalogPager extends StatelessWidget {
  const _CatalogPager({required this.page, required this.onPage});

  final CatalogProductPage page;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            onPressed: page.hasPrevious
                ? () => onPage(
                    page.offset > page.limit ? page.offset - page.limit : 0,
                  )
                : null,
            child: const Text('السابق', style: AppTypeScale.captionStyle),
          ),
          Text(
            '${page.offset + 1}',
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          TextButton(
            onPressed: page.hasNext
                ? () => onPage(page.offset + page.limit)
                : null,
            child: const Text('التالي', style: AppTypeScale.captionStyle),
          ),
        ],
      ),
    );
  }
}

class _CatalogDetailBody extends StatelessWidget {
  const _CatalogDetailBody({
    required this.state,
    required this.onBack,
    this.onAdd,
    this.onSetQuantity,
    this.onRemove,
    this.quantityOf,
  });

  final CatalogState state;
  final VoidCallback onBack;
  final ValueChanged<CatalogProduct>? onAdd;
  final CatalogQuantityAdd? onSetQuantity;
  final ValueChanged<CatalogProduct>? onRemove;
  final int Function(int productId)? quantityOf;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.product == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final CatalogProduct? product = state.product;
    if (product == null) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _refreshCatalog(context),
        child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('رجوع', style: AppTypeScale.labelStyle),
            ),
          ),
          Text(
            state.error ?? 'تعذر قراءة المنتج',
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
          ),
        ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshCatalog(context),
      child: CatalogProductDetail(
      product: product,
      onBack: onBack,
      addedQuantity: quantityOf?.call(product.id) ?? 0,
      onSetQuantity: product.canOrder && onSetQuantity != null
          ? (int quantity) => onSetQuantity!(product, quantity)
          : null,
      onAdd: product.canOrder && onAdd != null ? () => onAdd!(product) : null,
      onRemove: onRemove == null ? null : () => onRemove!(product),
    ),
    );
  }
}
