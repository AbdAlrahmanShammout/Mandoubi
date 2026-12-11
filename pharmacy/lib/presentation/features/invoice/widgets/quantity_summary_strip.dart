import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';

/// Paid, free, and total quantities in one compact strip.
class QuantitySummaryStrip extends StatelessWidget {
  const QuantitySummaryStrip({
    required this.paidQuantity,
    required this.freeQuantity,
    required this.totalQuantity,
    super.key,
  });

  final int paidQuantity;
  final int freeQuantity;
  final int totalQuantity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _QuantityCell(
            label: 'الكمية المدفوعة',
            value: paidQuantity,
            emphasize: true,
          ),
          const _QuantityDivider(),
          _QuantityCell(
            label: 'العدد المجاني',
            value: freeQuantity,
            emphasize: false,
          ),
          const _QuantityDivider(),
          _QuantityCell(
            label: 'المجموع الكلي',
            value: totalQuantity,
            emphasize: true,
          ),
        ],
      ),
    );
  }
}

class _QuantityCell extends StatelessWidget {
  const _QuantityCell({
    required this.label,
    required this.value,
    required this.emphasize,
  });

  final String label;
  final int value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: AppTypeScale.bodyStyle.copyWith(
              color: emphasize ? AppColors.primary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityDivider extends StatelessWidget {
  const _QuantityDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 32,
      color: AppColors.border,
    );
  }
}
