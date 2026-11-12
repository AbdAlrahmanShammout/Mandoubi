import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        const Text('تم إرسال الطلب', style: AppTypeScale.pageTitleStyle),
        const SizedBox(height: 8),
        Text(
          'رقم الطلب ${order.id}',
          key: const Key('invoice-order-id'),
          style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          '${InvoiceLabels.orderStatus(order.status)} · ${InvoiceLabels.date(order.createdAt)}',
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        for (final SubmittedInvoice invoice in order.invoices) ...[
          Text(
            CatalogLabels.category(invoice.category),
            style: AppTypeScale.sectionTitleStyle,
          ),
          const SizedBox(height: 4),
          Text(
            InvoiceLabels.invoiceStatus(invoice.status),
            key: Key('invoice-status-${invoice.id}'),
            style: AppTypeScale.bodyStyle,
          ),
          const SizedBox(height: 4),
          for (final InvoiceMoneyTotal total in invoice.totals)
            Text(
              InvoiceLabels.money(total.amount, total.currency),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          const SizedBox(height: 12),
        ],
        const Text('المجموع', style: AppTypeScale.sectionTitleStyle),
        const SizedBox(height: 4),
        for (final InvoiceMoneyTotal total in order.totals)
          Text(
            InvoiceLabels.money(total.amount, total.currency),
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: 16),
        OutlinedButton(
          key: const Key('invoice-new'),
          onPressed: onNewInvoice,
          child: const Text('فاتورة جديدة'),
        ),
      ],
    );
  }
}
