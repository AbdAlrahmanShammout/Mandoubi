import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';

/// Read-only view of the order created by submit. Lines cannot be changed.
class SubmittedOrderView extends StatelessWidget {
  const SubmittedOrderView({
    required this.order,
    required this.onNewInvoice,
    super.key,
  });

  final SubmittedOrder order;
  final VoidCallback onNewInvoice;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        _SentOrderCard(order: order),
        const SizedBox(height: 12),
        for (final SubmittedInvoice invoice in order.invoices) ...[
          _SentInvoiceCard(invoice: invoice),
          const SizedBox(height: 12),
        ],
        _OrderTotals(totals: order.totals),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('invoice-new'),
          onPressed: onNewInvoice,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('فاتورة جديدة'),
        ),
      ],
    );
  }
}

class _SentOrderCard extends StatelessWidget {
  const _SentOrderCard({required this.order});

  final SubmittedOrder order;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.darkPanel(accentEdge: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تم إرسال الطلب',
            style: AppTypeScale.captionStyle.copyWith(color: AppColors.mint),
          ),
          const SizedBox(height: 6),
          Text(
            'رقم الطلب ${order.id}',
            key: const Key('invoice-order-id'),
            style: AppTypeScale.pageTitleStyle.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            '${InvoiceLabels.orderStatus(order.status)} · ${InvoiceLabels.date(order.createdAt)}',
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.mint),
          ),
          const SizedBox(height: 4),
          Text(
            '${order.invoiceCount} فواتير',
            style: AppTypeScale.captionStyle.copyWith(
              color: const Color(0xFFA4B7AE),
            ),
          ),
        ],
      ),
    );
  }
}

class _SentInvoiceCard extends StatelessWidget {
  const _SentInvoiceCard({required this.invoice});

  final SubmittedInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(invoice.category);
    final Color statusColor = PharmacySurfaces.statusColor(invoice.status);
    return Container(
      decoration: PharmacySurfaces.card(accent: accent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.inset,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: PharmacySurfaces.soft(invoice.category),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.cardRadius),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  PharmacySurfaces.icon(invoice.category),
                  size: 18,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    CatalogLabels.category(invoice.category),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.labelStyle.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusPill(
                  label: InvoiceLabels.invoiceStatus(invoice.status),
                  color: statusColor,
                  statusKey: Key('invoice-status-${invoice.id}'),
                ),
                const SizedBox(height: 10),
                for (final InvoiceMoneyTotal total in invoice.totals)
                  Text(
                    InvoiceLabels.money(total.amount, total.currency),
                    style: AppTypeScale.bodyStyle.copyWith(
                      color: accent,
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.statusKey,
  });

  final String label;
  final Color color;
  final Key statusKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        key: statusKey,
        style: AppTypeScale.badgeStyle.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OrderTotals extends StatelessWidget {
  const _OrderTotals({required this.totals});

  final List<InvoiceMoneyTotal> totals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.darkPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المجموع',
            style: AppTypeScale.captionStyle.copyWith(
              color: const Color(0xFFA4B7AE),
            ),
          ),
          const SizedBox(height: 6),
          for (final InvoiceMoneyTotal total in totals)
            Text(
              InvoiceLabels.money(total.amount, total.currency),
              style: AppTypeScale.pageTitleStyle.copyWith(
                color: AppColors.mint,
              ),
            ),
        ],
      ),
    );
  }
}
