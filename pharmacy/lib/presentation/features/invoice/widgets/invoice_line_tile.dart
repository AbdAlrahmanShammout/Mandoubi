import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';
import 'package:pharmacy/presentation/features/invoice/widgets/quantity_summary_strip.dart';

/// One invoice line: paid quantity, free quantity, and the final quantity.
class InvoiceLineTile extends StatelessWidget {
  const InvoiceLineTile({
    required this.line,
    required this.now,
    required this.canEdit,
    this.onIncrease,
    this.onDecrease,
    this.onRemove,
    super.key,
  });

  final WorkingInvoiceLine line;
  final DateTime now;
  final bool canEdit;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final int productId = line.product.id;
    final int freeQuantity = line.freeQuantityAt(now);
    final bool atMinimum =
        line.paidQuantity <= line.product.minimumOrderQuantity;
    final bool atMaximum =
        line.paidQuantity >= line.product.maximumOrderQuantity;
    final bool hasOffer = line.product.isOfferInForceAt(now);
    return Container(
      key: Key('invoice-line-$productId'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset, vertical: 10),
      decoration: PharmacySurfaces.card(
        accent: PharmacySurfaces.accent(line.product.category),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CatalogProductImage(imageUrl: line.product.imageUrl, size: 40),
              const SizedBox(width: 10),
              Expanded(child: _LineFacts(line: line)),
            ],
          ),
          if (hasOffer) ...[
            const SizedBox(height: 8),
            _OfferChip(line: line, productId: productId),
          ],
          const SizedBox(height: 8),
          QuantitySummaryStrip(
            key: Key('invoice-quantities-$productId'),
            paidQuantity: line.paidQuantity,
            freeQuantity: freeQuantity,
            totalQuantity: line.totalQuantityAt(now),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (canEdit)
                _QuantityStepper(
                  productId: productId,
                  paidQuantity: line.paidQuantity,
                  canDecrease: !atMinimum,
                  canIncrease: !atMaximum,
                  onDecrease: onDecrease,
                  onIncrease: onIncrease,
                ),
              const Spacer(),
              _PriceBlock(
                amount: InvoiceLabels.money(
                  line.lineAmount,
                  line.product.invoiceCurrency,
                ),
                productId: productId,
                onRemove: canEdit ? onRemove : null,
              ),
            ],
          ),
          if (line.exceedsStockAt(now)) ...[
            const SizedBox(height: 4),
            Text(
              InvoiceLabels.stockWarning,
              key: Key('invoice-stock-$productId'),
              style: AppTypeScale.captionStyle.copyWith(color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _OfferChip extends StatelessWidget {
  const _OfferChip({required this.line, required this.productId});

  final WorkingInvoiceLine line;
  final int productId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      ),
      child: Text(
        'عرض: اشترِ ${line.product.offerPaidUnits} واحصل على ${line.product.offerFreeUnits} مجاناً',
        key: Key('invoice-offer-$productId'),
        style: AppTypeScale.captionStyle.copyWith(
          color: AppColors.warning,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LineFacts extends StatelessWidget {
  const _LineFacts({required this.line});

  final WorkingInvoiceLine line;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          line.product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          InvoiceLabels.money(
            line.product.pharmacyUnitPrice,
            line.product.invoiceCurrency,
          ),
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({
    required this.amount,
    required this.productId,
    required this.onRemove,
  });

  final String amount;
  final int productId;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          amount,
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (onRemove != null)
          TextButton.icon(
            key: Key('invoice-remove-$productId'),
            onPressed: onRemove,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              textStyle: AppTypeScale.labelStyle,
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('إزالة'),
          ),
      ],
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.productId,
    required this.paidQuantity,
    required this.canDecrease,
    required this.canIncrease,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int productId;
  final int paidQuantity;
  final bool canDecrease;
  final bool canIncrease;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          buttonKey: Key('invoice-increase-$productId'),
          icon: Icons.add,
          tooltip: 'زيادة الكمية المدفوعة',
          onPressed: canIncrease ? onIncrease : null,
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$paidQuantity',
            textAlign: TextAlign.center,
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        _StepButton(
          buttonKey: Key('invoice-decrease-$productId'),
          icon: Icons.remove,
          tooltip: 'إنقاص الكمية المدفوعة',
          onPressed: canDecrease ? onDecrease : null,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onPressed != null;
    final Color foreground = isEnabled ? AppColors.primary : AppColors.navIdle;
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size.square(40),
        maximumSize: const Size.square(40),
        padding: EdgeInsets.zero,
        backgroundColor: isEnabled ? AppColors.primarySoft : AppColors.background,
        foregroundColor: foreground,
        disabledBackgroundColor: AppColors.background,
        disabledForegroundColor: foreground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        ),
      ),
    );
  }
}
