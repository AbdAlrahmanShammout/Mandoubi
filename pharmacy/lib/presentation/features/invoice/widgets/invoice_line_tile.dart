import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';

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
    return Container(
      key: Key('invoice-line-$productId'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.inset,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CatalogProductImage(imageUrl: line.product.imageUrl, size: 44),
              const SizedBox(width: 10),
              Expanded(child: _LineFacts(line: line)),
            ],
          ),
          const SizedBox(height: 8),
          Column(
            key: Key('invoice-quantities-$productId'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _QuantityRow(label: 'الكمية المدفوعة', value: line.paidQuantity),
              const SizedBox(height: 6),
              _QuantityRow(label: 'العدد المجاني', value: freeQuantity),
              const SizedBox(height: 6),
              _QuantityRow(
                label: 'المجموع الكلي',
                value: line.totalQuantityAt(now),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            InvoiceLabels.money(line.lineAmount, line.product.invoiceCurrency),
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
          if (line.exceedsStockAt(now)) ...[
            const SizedBox(height: 4),
            Text(
              InvoiceLabels.stockWarning,
              key: Key('invoice-stock-$productId'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
          ],
          if (canEdit) ...[
            const SizedBox(height: 8),
            _QuantityControls(
              productId: productId,
              paidQuantity: line.paidQuantity,
              canDecrease: !atMinimum,
              canIncrease: !atMaximum,
              onDecrease: onDecrease,
              onIncrease: onIncrease,
              onRemove: onRemove,
            ),
          ],
        ],
      ),
    );
  }
}

class _QuantityRow extends StatelessWidget {
  const _QuantityRow({required this.label, required this.value});

  final String label;
  final int value;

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
        Text(
          '$value',
          style: AppTypeScale.labelStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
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

class _QuantityControls extends StatelessWidget {
  const _QuantityControls({
    required this.productId,
    required this.paidQuantity,
    required this.canDecrease,
    required this.canIncrease,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final int productId;
  final int paidQuantity;
  final bool canDecrease;
  final bool canIncrease;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepButton(
          buttonKey: Key('invoice-decrease-$productId'),
          icon: Icons.remove,
          tooltip: 'إنقاص الكمية المدفوعة',
          onPressed: canDecrease ? onDecrease : null,
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$paidQuantity',
            textAlign: TextAlign.center,
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        _StepButton(
          buttonKey: Key('invoice-increase-$productId'),
          icon: Icons.add,
          tooltip: 'زيادة الكمية المدفوعة',
          onPressed: canIncrease ? onIncrease : null,
        ),
        const Spacer(),
        TextButton(
          key: Key('invoice-remove-$productId'),
          onPressed: onRemove,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.danger,
            textStyle: AppTypeScale.labelStyle,
            minimumSize: const Size(0, AppSpacing.iconButton),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('إزالة'),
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
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size.square(AppSpacing.iconButton),
        maximumSize: const Size.square(AppSpacing.iconButton),
        padding: EdgeInsets.zero,
        foregroundColor: AppColors.primary,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}
