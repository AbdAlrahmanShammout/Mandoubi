import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';

/// One submitted order. Opening it does not offer edit or cancel.
class OrderSummaryTile extends StatelessWidget {
  const OrderSummaryTile({
    required this.order,
    required this.onOpen,
    super.key,
  });

  final PharmacyOrder order;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: InkWell(
        key: Key('order-row-${order.id}'),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'طلب ${order.id}',
                style: AppTypeScale.bodyStyle.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${InvoiceLabels.date(order.createdAt)} · ${InvoiceLabels.orderStatus(order.status)}',
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'عدد الفواتير ${order.invoiceCount}',
                style: AppTypeScale.captionStyle,
              ),
              for (final InvoiceMoneyTotal total in order.totals)
                Text(
                  InvoiceLabels.money(total.amount, total.currency),
                  style: AppTypeScale.captionStyle.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              for (final invoice in order.invoices)
                Text(
                  '${CatalogLabels.category(invoice.category)} · ${InvoiceLabels.invoiceStatus(invoice.status)}',
                  style: AppTypeScale.captionStyle.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
