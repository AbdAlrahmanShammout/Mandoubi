import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice_item.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';
import 'package:pharmacy/presentation/features/invoice/widgets/quantity_summary_strip.dart';

/// Read-only category invoice. The snapshot has no image and no warehouse.
class InvoiceSnapshotView extends StatelessWidget {
  const InvoiceSnapshotView({
    required this.invoice,
    required this.onBack,
    this.onRefresh,
    super.key,
  });

  final PharmacyInvoice invoice;
  final VoidCallback onBack;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(invoice.category);
    final Color statusColor = PharmacySurfaces.statusColor(invoice.status);
    final Widget list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        _Back(label: 'الطلب', onPressed: onBack),
        const SizedBox(height: 12),
        _InvoiceSummary(
          invoice: invoice,
          accent: accent,
          statusColor: statusColor,
        ),
        if (invoice.totals.isNotEmpty) ...[
          const SizedBox(height: 12),
          _TotalsCard(totals: invoice.totals),
        ],
        if (invoice.hasRejectionNote) ...[
          const SizedBox(height: 12),
          _RejectionNote(invoice: invoice),
        ],
        if (invoice.hasAcceptanceNote) ...[
          const SizedBox(height: 12),
          _AcceptanceNote(notes: invoice.notes!.trim()),
        ],
        const SizedBox(height: 18),
        const Text('البنود', style: AppTypeScale.sectionTitleStyle),
        const SizedBox(height: 10),
        for (final PharmacyInvoiceItem item in invoice.items) ...[
          _SnapshotLine(item: item, accent: accent),
          const SizedBox(height: 12),
        ],
      ],
    );
    final Future<void> Function()? onRefresh = this.onRefresh;
    if (onRefresh == null) {
      return list;
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: list,
    );
  }
}

class _InvoiceSummary extends StatelessWidget {
  const _InvoiceSummary({
    required this.invoice,
    required this.accent,
    required this.statusColor,
  });

  final PharmacyInvoice invoice;
  final Color accent;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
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
                    style: AppTypeScale.labelStyle.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _StatusPill(
                  label: InvoiceLabels.invoiceStatus(invoice.status),
                  color: statusColor,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'فاتورة ${invoice.id}',
                  style: AppTypeScale.pageTitleStyle,
                ),
                const SizedBox(height: 6),
                Text(
                  'طلب ${invoice.orderId} · ${InvoiceLabels.date(invoice.createdAt)}',
                  style: AppTypeScale.captionStyle.copyWith(
                    color: AppColors.textSecondary,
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
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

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
        key: const Key('invoice-detail-status'),
        style: AppTypeScale.badgeStyle.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.totals});

  final List<InvoiceMoneyTotal> totals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.darkPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < totals.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            Text(
              totals[index].currency == InvoiceCurrency.syp
                  ? 'الإجمالي بالليرة'
                  : 'الإجمالي بالدولار',
              style: AppTypeScale.captionStyle.copyWith(
                color: const Color(0xFFA4B7AE),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              InvoiceLabels.money(totals[index].amount, totals[index].currency),
              style: AppTypeScale.pageTitleStyle.copyWith(
                color: AppColors.mint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RejectionNote extends StatelessWidget {
  const _RejectionNote({required this.invoice});

  final PharmacyInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final String? reason = _trimmed(invoice.rejectionReasonLabel);
    final String? note = _trimmed(invoice.customReason);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: AppColors.danger),
              SizedBox(width: 6),
              Text('سبب الرفض', style: AppTypeScale.labelStyle),
            ],
          ),
          if (reason != null) ...[
            const SizedBox(height: 8),
            Text(
              reason,
              key: const Key('invoice-rejection'),
              style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(
              note,
              key: const Key('invoice-custom-reason'),
              style: AppTypeScale.bodyStyle,
            ),
          ],
        ],
      ),
    );
  }

  String? _trimmed(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return value.trim();
  }
}

class _AcceptanceNote extends StatelessWidget {
  const _AcceptanceNote({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: AppColors.primary),
              SizedBox(width: 6),
              Text('الملاحظات', style: AppTypeScale.labelStyle),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            notes,
            key: const Key('invoice-notes'),
            style: AppTypeScale.bodyStyle,
          ),
        ],
      ),
    );
  }
}

class _SnapshotLine extends StatelessWidget {
  const _SnapshotLine({required this.item, required this.accent});

  final PharmacyInvoiceItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final bool hasOffer =
        item.offerPaidUnits != null && item.offerFreeUnits != null;
    return Container(
      key: Key('snapshot-line-${item.id}'),
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.card(accent: accent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.productName,
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            InvoiceLabels.money(item.unitPrice, item.currency),
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.barcode,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          QuantitySummaryStrip(
            paidQuantity: item.paidQuantity,
            freeQuantity: item.freeQuantity,
            totalQuantity: item.totalQuantity,
          ),
          const SizedBox(height: 12),
          _PriceRow(
            label: 'سعر المستهلك',
            value: InvoiceLabels.money(item.consumerUnitPrice, item.currency),
          ),
          const SizedBox(height: 12),
          Text(
            InvoiceLabels.money(item.lineAmount, item.currency),
            style: AppTypeScale.bodyStyle.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (hasOffer) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
              ),
              child: Text(
                'عرض: اشترِ ${item.offerPaidUnits} واحصل على ${item.offerFreeUnits} مجاناً',
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(value, style: AppTypeScale.labelStyle),
      ],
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
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_back, size: 18),
        label: Text(label, style: AppTypeScale.labelStyle),
      ),
    );
  }
}
