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
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_detail.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_row.dart';

/// Products tab: categories, server search, and product detail.
class CatalogPage extends StatefulWidget {
  const CatalogPage({this.onAdd, super.key});

  /// Called when an orderable product is added. Unavailable products never call it.
  final ValueChanged<CatalogProduct>? onAdd;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogBloc, CatalogState>(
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
              onCategory: (ProductCategory category) =>
                  _search(context, category: category),
            ),
            CatalogSurface.results => _CatalogResults(
              state: state,
              onAdd: widget.onAdd,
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
              onBack: () =>
                  context.read<CatalogBloc>().add(const CatalogStepBack()),
            ),
          },
        );
      },
    );
  }

  void _search(BuildContext context, {required ProductCategory? category}) {
    context.read<CatalogBloc>().add(
      CatalogSearchRequested(
        search: _searchController.text,
        category: category,
      ),
    );
  }
}

class _CatalogBrowse extends StatelessWidget {
  const _CatalogBrowse({
    required this.controller,
    required this.onSearch,
    required this.onCategory,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final ValueChanged<ProductCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        const Text('المنتجات', style: AppTypeScale.pageTitleStyle),
        const SizedBox(height: 12),
        TextField(
          key: const Key('catalog-search'),
          controller: controller,
          style: AppTypeScale.fieldStyle,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
          decoration: InputDecoration(
            hintText: 'الاسم أو الباركود',
            suffixIcon: IconButton(
              tooltip: 'بحث',
              onPressed: onSearch,
              icon: const Icon(Icons.search, size: AppSpacing.icon),
            ),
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
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                color: AppColors.primarySoft,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.medication_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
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
              const Icon(
                Icons.chevron_left,
                size: 18,
                color: AppColors.primary,
              ),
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
  });

  final CatalogState state;
  final VoidCallback onBack;
  final ValueChanged<int> onOpen;
  final ValueChanged<int> onPage;
  final ValueChanged<CatalogProduct>? onAdd;

  @override
  Widget build(BuildContext context) {
    final CatalogProductPage? page = state.page;
    final String title = state.category == null
        ? 'نتائج البحث'
        : CatalogLabels.category(state.category!);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward, size: 18),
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
        if (state.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.error != null)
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
              onAdd: product.canOrder && onAdd != null
                  ? () => onAdd!(product)
                  : null,
            ),
            const SizedBox(height: 8),
          ],
          _CatalogPager(page: page, onPage: onPage),
        ],
      ],
    );
  }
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
  });

  final CatalogState state;
  final VoidCallback onBack;
  final ValueChanged<CatalogProduct>? onAdd;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final CatalogProduct? product = state.product;
    if (state.error != null || product == null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          TextButton(
            onPressed: onBack,
            child: const Text('رجوع', style: AppTypeScale.labelStyle),
          ),
          Text(
            state.error ?? 'تعذر قراءة المنتج',
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
          ),
        ],
      );
    }
    return CatalogProductDetail(
      product: product,
      onBack: onBack,
      onAdd: product.canOrder && onAdd != null ? () => onAdd!(product) : null,
    );
  }
}
