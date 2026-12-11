import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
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
    final Color statusColor = PharmacySurfaces.statusColor(order.status);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        key: Key('order-row-${order.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: PharmacySurfaces.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ORD-${order.id}',
                          style: AppTypeScale.bodyStyle.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          InvoiceLabels.date(order.createdAt),
                          style: AppTypeScale.captionStyle.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _OrderBadge(
                    label: InvoiceLabels.orderStatus(order.status),
                    color: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final InvoiceMoneyTotal total in order.totals)
                    _OrderMoney(
                      label: InvoiceLabels.money(total.amount, total.currency),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final invoice in order.invoices)
                    _CategoryChip(
                      label:
                          '${CatalogLabels.category(invoice.category)} · ${InvoiceLabels.invoiceStatus(invoice.status)}',
                      color: PharmacySurfaces.accent(invoice.category),
                      background: PharmacySurfaces.soft(invoice.category),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '${order.invoiceCount} فواتير',
                    style: AppTypeScale.captionStyle.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'فتح الطلب',
                    style: AppTypeScale.captionStyle.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderBadge extends StatelessWidget {
  const _OrderBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: AppTypeScale.badgeStyle.copyWith(color: color)),
    );
  }
}

class _OrderMoney extends StatelessWidget {
  const _OrderMoney({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypeScale.captionStyle.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypeScale.captionStyle.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
