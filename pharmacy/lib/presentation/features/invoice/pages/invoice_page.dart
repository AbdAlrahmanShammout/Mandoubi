import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_state.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';
import 'package:pharmacy/presentation/features/invoice/widgets/invoice_line_tile.dart';
import 'package:pharmacy/presentation/features/invoice/widgets/submitted_order_view.dart';

/// Invoice tab: edit paid quantities, confirm, then show the created order.
class InvoicePage extends StatelessWidget {
  const InvoicePage({this.onOpenCatalog, super.key});

  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoiceBloc, InvoiceState>(
      builder: (BuildContext context, InvoiceState state) {
        final DateTime now = DateTime.now();
        return PopScope(
          canPop: state.surface == InvoiceSurface.editing,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (didPop) {
              return;
            }
            if (state.surface == InvoiceSurface.review) {
              context.read<InvoiceBloc>().add(const InvoiceReviewClosed());
              return;
            }
            context.read<InvoiceBloc>().add(const InvoiceReset());
          },
          child:
              state.surface == InvoiceSurface.submitted && state.order != null
              ? SubmittedOrderView(
                  order: state.order!,
                  onNewInvoice: () =>
                      context.read<InvoiceBloc>().add(const InvoiceReset()),
                )
              : _InvoiceEditor(
                  state: state,
                  now: now,
                  onOpenCatalog: onOpenCatalog,
                ),
        );
      },
    );
  }
}

class _InvoiceEditor extends StatelessWidget {
  const _InvoiceEditor({
    required this.state,
    required this.now,
    this.onOpenCatalog,
  });

  final InvoiceState state;
  final DateTime now;
  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    final DateTime clock = now;
    final bool reviewing = state.surface == InvoiceSurface.review;
    final bool blocked = state.invoice.hasStockWarningAt(clock);
    final String? minimumMessage = _minimumMessage(state);
    return DefaultTabController(
      length: WorkingInvoice.groupOrder.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (reviewing)
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                12,
                AppSpacing.page,
                0,
              ),
              child: _ReviewWarning(),
            ),
          if (state.notice != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                8,
                AppSpacing.page,
                0,
              ),
              child: Text(
                state.notice!,
                key: const Key('invoice-notice'),
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.danger,
                ),
              ),
            ),
          if (state.invoice.isNotEmpty)
            _CategoryTabBar(invoice: state.invoice),
          Expanded(
            child: state.invoice.isEmpty
                ? _EmptyInvoice(onOpenCatalog: onOpenCatalog)
                : TabBarView(
                    children: [
                      for (final ProductCategory category
                          in WorkingInvoice.groupOrder)
                        _CategoryTabView(
                          category: category,
                          invoice: state.invoice,
                          now: clock,
                          canEdit: !reviewing && !state.isSubmitting,
                          onIncrease: (WorkingInvoiceLine line) =>
                              _change(context, line, line.paidQuantity + 1),
                          onDecrease: (WorkingInvoiceLine line) =>
                              _change(context, line, line.paidQuantity - 1),
                          onRemove: (WorkingInvoiceLine line) =>
                              context.read<InvoiceBloc>().add(
                                InvoiceLineRemoved(line.product.id),
                              ),
                        ),
                    ],
                  ),
          ),
          if (state.invoice.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                8,
                AppSpacing.page,
                12,
              ),
              child: _InvoiceTotals(totals: state.invoice.totals),
            ),
          if (state.invoice.isNotEmpty)
            _InvoiceActions(
              reviewing: reviewing,
              blocked: blocked,
              minimumMessage: minimumMessage,
              isSubmitting: state.isSubmitting,
              error: state.error,
            ),
        ],
      ),
    );
  }

  String? _minimumMessage(InvoiceState state) {
    final OrderMinimum? minimum = state.orderMinimum;
    if (minimum == null || state.invoice.clearsMinimum(minimum)) {
      return null;
    }
    return InvoiceLabels.belowMinimum(state.invoice.unclearedCategories(minimum));
  }

  void _change(
    BuildContext context,
    WorkingInvoiceLine line,
    int paidQuantity,
  ) {
    context.read<InvoiceBloc>().add(
      InvoiceQuantityChanged(
        productId: line.product.id,
        paidQuantity: paidQuantity,
      ),
    );
  }
}

class _CategoryTabBar extends StatelessWidget {
  const _CategoryTabBar({required this.invoice});

  final WorkingInvoice invoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: TabBar(
        key: const Key('invoice-category-tabs'),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppSpacing.controlRadius - 3),
        ),
        indicatorPadding: const EdgeInsets.all(3),
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: AppTypeScale.labelStyle,
        unselectedLabelStyle: AppTypeScale.labelStyle,
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
        tabs: [
          for (final ProductCategory category in WorkingInvoice.groupOrder)
            Tab(
              height: 42,
              child: _CategoryTabLabel(
                category: category,
                count: _countLines(category),
              ),
            ),
        ],
      ),
    );
  }

  int _countLines(ProductCategory category) {
    return invoice.lines
        .where((WorkingInvoiceLine line) => line.product.category == category)
        .length;
  }
}

class _CategoryTabLabel extends StatelessWidget {
  const _CategoryTabLabel({required this.category, required this.count});

  final ProductCategory category;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            CatalogLabels.category(category),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (count > 0) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: PharmacySurfaces.accent(category).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$count',
              style: AppTypeScale.captionStyle.copyWith(
                color: PharmacySurfaces.accent(category),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryTabView extends StatelessWidget {
  const _CategoryTabView({
    required this.category,
    required this.invoice,
    required this.now,
    required this.canEdit,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
  });

  final ProductCategory category;
  final WorkingInvoice invoice;
  final DateTime now;
  final bool canEdit;
  final ValueChanged<WorkingInvoiceLine> onIncrease;
  final ValueChanged<WorkingInvoiceLine> onDecrease;
  final ValueChanged<WorkingInvoiceLine> onRemove;

  @override
  Widget build(BuildContext context) {
    final List<WorkingInvoiceLine> lines = [
      for (final WorkingInvoiceLine line in invoice.lines)
        if (line.product.category == category) line,
    ];
    if (lines.isEmpty) {
      return Center(
        child: Text(
          'لا توجد منتجات في هذه الفئة',
          key: Key('invoice-tab-empty-${category.apiValue}'),
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      children: [
        const SizedBox(height: 12),
        _InvoiceGroup(
          group: WorkingInvoiceGroup(category: category, lines: lines),
          now: now,
          canEdit: canEdit,
          onIncrease: onIncrease,
          onDecrease: onDecrease,
          onRemove: onRemove,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _EmptyInvoice extends StatelessWidget {
  const _EmptyInvoice({this.onOpenCatalog});

  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Align(
        alignment: Alignment.topRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'لا توجد منتجات في الفاتورة',
              key: const Key('invoice-empty'),
              style: AppTypeScale.bodyStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (onOpenCatalog != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('invoice-open-catalog'),
                onPressed: onOpenCatalog,
                icon: const Icon(Icons.medication_outlined, size: 18),
                label: const Text('تصفح المنتجات'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InvoiceActions extends StatelessWidget {
  const _InvoiceActions({
    required this.reviewing,
    required this.blocked,
    required this.minimumMessage,
    required this.isSubmitting,
    required this.error,
  });

  final bool reviewing;
  final bool blocked;
  final String? minimumMessage;
  final bool isSubmitting;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.page),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (blocked) ...[
            Text(
              InvoiceLabels.stockWarning,
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (minimumMessage != null) ...[
            Text(
              minimumMessage!,
              key: const Key('invoice-minimum'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (error != null) ...[
            Text(
              error!,
              key: const Key('invoice-error'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (reviewing)
            FilledButton.icon(
              key: const Key('invoice-submit'),
              onPressed: isSubmitting || blocked || minimumMessage != null
                  ? null
                  : () => context.read<InvoiceBloc>().add(
                      const InvoiceSubmitRequested(),
                    ),
              icon: const Icon(Icons.send_outlined, size: 18),
              label: Text(isSubmitting ? 'جارٍ الإرسال' : 'تأكيد الإرسال'),
            )
          else
            FilledButton.icon(
              key: const Key('invoice-review'),
              onPressed: () =>
                  context.read<InvoiceBloc>().add(const InvoiceReviewOpened()),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('مراجعة وإرسال'),
            ),
          if (reviewing) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: isSubmitting
                  ? null
                  : () => context.read<InvoiceBloc>().add(
                      const InvoiceReviewClosed(),
                    ),
              child: const Text('رجوع إلى الفاتورة'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewWarning extends StatelessWidget {
  const _ReviewWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        border: Border.all(color: const Color(0xFFEAD1A8)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, size: 16, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              InvoiceLabels.cannotEdit,
              style: AppTypeScale.captionStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceGroup extends StatelessWidget {
  const _InvoiceGroup({
    required this.group,
    required this.now,
    required this.canEdit,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
  });

  final WorkingInvoiceGroup group;
  final DateTime now;
  final bool canEdit;
  final ValueChanged<WorkingInvoiceLine> onIncrease;
  final ValueChanged<WorkingInvoiceLine> onDecrease;
  final ValueChanged<WorkingInvoiceLine> onRemove;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(group.category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.inset,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: PharmacySurfaces.soft(group.category),
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          ),
          child: Row(
            children: [
              Icon(
                PharmacySurfaces.icon(group.category),
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'ستصبح فاتورة مستقلة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypeScale.captionStyle.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final WorkingInvoiceLine line in group.lines) ...[
          const SizedBox(height: 8),
          InvoiceLineTile(
            line: line,
            now: now,
            canEdit: canEdit,
            onIncrease: () => onIncrease(line),
            onDecrease: () => onDecrease(line),
            onRemove: () => onRemove(line),
          ),
        ],
      ],
    );
  }
}

class _InvoiceTotals extends StatelessWidget {
  const _InvoiceTotals({required this.totals});

  final List<InvoiceMoneyTotal> totals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.darkPanel(),
      child: Row(
        children: [
          for (final InvoiceMoneyTotal total in totals)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    total.currency == InvoiceCurrency.syp
                        ? 'الإجمالي بالليرة'
                        : 'الإجمالي بالدولار',
                    style: AppTypeScale.captionStyle.copyWith(
                      color: const Color(0xFFA4B7AE),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    InvoiceLabels.money(total.amount, total.currency),
                    key: Key('invoice-total-${total.currency.apiValue}'),
                    style: AppTypeScale.bodyStyle.copyWith(
                      color: AppColors.mint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
