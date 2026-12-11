import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/quantity_presets.dart';

/// Compact sheet that picks a paid quantity within the product order limits.
/// Resolves with the chosen quantity, or nothing when dismissed.
Future<int?> showQuantitySheet({
  required BuildContext context,
  required CatalogProduct product,
  int initialQuantity = 0,
}) {
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.sheetRadius),
      ),
    ),
    builder: (BuildContext _) => _QuantitySheet(
      product: product,
      initialQuantity: initialQuantity,
    ),
  );
}

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({required this.product, required this.initialQuantity});

  final CatalogProduct product;
  final int initialQuantity;

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.initialQuantity > 0
        ? widget.initialQuantity.clamp(_minimum, _maximum)
        : _minimum;
  }

  int get _minimum {
    final int minimum = widget.product.minimumOrderQuantity;
    return minimum < 1 ? 1 : minimum;
  }

  int get _maximum {
    final int maximum = widget.product.maximumOrderQuantity;
    return maximum < _minimum ? _minimum : maximum;
  }

  void _select(int quantity) {
    setState(() => _quantity = quantity.clamp(_minimum, _maximum));
  }

  @override
  Widget build(BuildContext context) {
    final List<int> presets = buildQuantityPresets(widget.product);
    final bool updating = widget.initialQuantity > 0;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.page,
          AppSpacing.inset,
          AppSpacing.page,
          AppSpacing.page,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.sectionTitleStyle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$_quantity',
                  key: const Key('quantity-value'),
                  style: AppTypeScale.pageTitleStyle.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'اختر الكمية ضمن حد الطلب ${widget.product.minimumOrderQuantity}–${widget.product.maximumOrderQuantity}',
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (presets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final int preset in presets)
                    _PresetChip(
                      label: '$preset',
                      selected: preset == _quantity,
                      onPressed: () => _select(preset),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                _StepButton(
                  icon: Icons.remove,
                  enabled: _quantity > _minimum,
                  onPressed: () => _select(_quantity - 1),
                ),
                Expanded(
                  child: Text(
                    '$_quantity',
                    textAlign: TextAlign.center,
                    style: AppTypeScale.pageTitleStyle.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
                _StepButton(
                  icon: Icons.add,
                  enabled: _quantity < _maximum,
                  onPressed: () => _select(_quantity + 1),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('quantity-confirm'),
              onPressed: () => Navigator.of(context).pop(_quantity),
              icon: Icon(updating ? Icons.check : Icons.add, size: 18),
              label: Text(
                updating
                    ? 'تحديث الكمية إلى $_quantity'
                    : 'إضافة $_quantity إلى الفاتورة',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.28)
                  : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTypeScale.labelStyle.copyWith(
              color: selected ? AppColors.primary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? AppColors.primarySoft : AppColors.background,
      borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.primary : AppColors.navIdle,
          ),
        ),
      ),
    );
  }
}
