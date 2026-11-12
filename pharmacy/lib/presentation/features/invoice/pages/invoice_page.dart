import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.page,
            AppSpacing.page,
            0,
          ),
          child: Text(
            'الفاتورة',
            key: Key('shell-page-title'),
            style: AppTypeScale.pageTitleStyle,
          ),
        ),
        if (state.notice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              state.notice!,
              key: const Key('invoice-notice'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
          ),
        Expanded(
          child: state.invoice.isEmpty
              ? _EmptyInvoice(onOpenCatalog: onOpenCatalog)
              : ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  children: [
                    for (final WorkingInvoiceGroup group
                        in state.invoice.groups) ...[
                      const SizedBox(height: 12),
                      Text(
                        CatalogLabels.category(group.category),
                        style: AppTypeScale.sectionTitleStyle,
                      ),
                      for (final WorkingInvoiceLine line in group.lines)
                        InvoiceLineTile(
                          line: line,
                          now: clock,
                          canEdit: !reviewing && !state.isSubmitting,
                          onIncrease: () =>
                              _change(context, line, line.paidQuantity + 1),
                          onDecrease: () =>
                              _change(context, line, line.paidQuantity - 1),
                          onRemove: () => context.read<InvoiceBloc>().add(
                            InvoiceLineRemoved(line.product.id),
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      'المجموع',
                      style: AppTypeScale.sectionTitleStyle,
                    ),
                    for (final InvoiceMoneyTotal total in state.invoice.totals)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          InvoiceLabels.money(total.amount, total.currency),
                          key: Key('invoice-total-${total.currency.apiValue}'),
                          style: AppTypeScale.bodyStyle.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        if (state.invoice.isNotEmpty)
          _InvoiceActions(
            reviewing: reviewing,
            blocked: blocked,
            isSubmitting: state.isSubmitting,
            error: state.error,
          ),
      ],
    );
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
              OutlinedButton(
                key: const Key('invoice-open-catalog'),
                onPressed: onOpenCatalog,
                child: const Text('تصفح المنتجات'),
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
    required this.isSubmitting,
    required this.error,
  });

  final bool reviewing;
  final bool blocked;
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
          if (reviewing) ...[
            Text(
              InvoiceLabels.cannotEdit,
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (blocked) ...[
            Text(
              InvoiceLabels.stockWarning,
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
            FilledButton(
              key: const Key('invoice-submit'),
              onPressed: isSubmitting || blocked
                  ? null
                  : () => context.read<InvoiceBloc>().add(
                      const InvoiceSubmitRequested(),
                    ),
              child: Text(isSubmitting ? 'جارٍ الإرسال' : 'تأكيد الإرسال'),
            )
          else
            FilledButton(
              key: const Key('invoice-review'),
              onPressed: () =>
                  context.read<InvoiceBloc>().add(const InvoiceReviewOpened()),
              child: const Text('مراجعة وإرسال'),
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
