import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice_item.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';

/// Read-only category invoice. The snapshot has no image and no warehouse.
class InvoiceSnapshotView extends StatelessWidget {
  const InvoiceSnapshotView({
    required this.invoice,
    required this.onBack,
    super.key,
  });

  final PharmacyInvoice invoice;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Back(label: 'الطلب', onPressed: onBack),
        const SizedBox(height: 12),
        Text('فاتورة ${invoice.id}', style: AppTypeScale.pageTitleStyle),
        const SizedBox(height: 4),
        Text(
          '${CatalogLabels.category(invoice.category)} · ${InvoiceLabels.invoiceStatus(invoice.status)}',
          key: const Key('invoice-detail-status'),
          style: AppTypeScale.bodyStyle,
        ),
        const SizedBox(height: 2),
        Text(
          'طلب ${invoice.orderId}',
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        for (final InvoiceMoneyTotal total in invoice.totals)
          Text(
            InvoiceLabels.money(total.amount, total.currency),
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        if (invoice.hasRejectionNote) ...[
          const SizedBox(height: 12),
          if (_hasText(invoice.rejectionReasonLabel))
            Text(
              invoice.rejectionReasonLabel!.trim(),
              key: const Key('invoice-rejection'),
              style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
            ),
          if (_hasText(invoice.customReason))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                invoice.customReason!.trim(),
                key: const Key('invoice-custom-reason'),
                style: AppTypeScale.bodyStyle,
              ),
            ),
        ],
        const SizedBox(height: 12),
        for (final PharmacyInvoiceItem item in invoice.items)
          _SnapshotLine(item: item),
      ],
    );
  }
}

class _SnapshotLine extends StatelessWidget {
  const _SnapshotLine({required this.item});

  final PharmacyInvoiceItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('snapshot-line-${item.id}'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.productName,
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            '${item.barcode} · ${CatalogLabels.saleUnit(item.saleUnit)}',
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'مدفوع ${item.paidQuantity} · مجاني ${item.freeQuantity} · النهائية ${item.totalQuantity}',
            style: AppTypeScale.labelStyle,
          ),
          const SizedBox(height: 2),
          Text(
            'سعر الوحدة ${InvoiceLabels.money(item.unitPrice, item.currency)}',
            style: AppTypeScale.captionStyle,
          ),
          Text(
            'سعر المستهلك ${InvoiceLabels.money(item.consumerUnitPrice, item.currency)}',
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            InvoiceLabels.money(item.lineAmount, item.currency),
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
          if (item.offerPaidUnits != null && item.offerFreeUnits != null)
            Text(
              'عرض: اشترِ ${item.offerPaidUnits} واحصل على ${item.offerFreeUnits} مجاناً',
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.warning,
              ),
            ),
        ],
      ),
    );
  }
}

class _Back extends StatelessWidget {
  const _Back({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_forward, size: 18),
        label: Text(label, style: AppTypeScale.labelStyle),
      ),
    );
  }
}

bool _hasText(String? value) {
  return value != null && value.trim().isNotEmpty;
}
