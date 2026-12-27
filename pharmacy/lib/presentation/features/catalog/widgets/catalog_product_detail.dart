import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/quantity_presets.dart';

/// Product detail. The add action is absent when the product cannot be ordered.
class CatalogProductDetail extends StatelessWidget {
  const CatalogProductDetail({
    required this.product,
    required this.onBack,
    this.addedQuantity = 0,
    this.onSetQuantity,
    this.onAdd,
    this.onRemove,
    super.key,
  });

  final CatalogProduct product;
  final VoidCallback onBack;
  final int addedQuantity;
  final ValueChanged<int>? onSetQuantity;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(product.category);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        _BackButton(label: 'المنتجات', onPressed: onBack),
        const SizedBox(height: 12),
        Container(
          height: 190,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                PharmacySurfaces.soft(product.category),
                accent.withValues(alpha: 0.16),
              ],
            ),
          ),
          child: CatalogProductImage(imageUrl: product.imageUrl, size: 110),
        ),
        const SizedBox(height: 14),
        Text(
          CatalogLabels.category(product.category),
          style: AppTypeScale.captionStyle.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(product.name, style: AppTypeScale.productTitleStyle),
        const SizedBox(height: 4),
        Text(
          '${product.manufacturerName} · ${product.activeIngredient}',
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (product.description.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.inset),
            decoration: PharmacySurfaces.card(),
            child: Text(
              product.description,
              style: AppTypeScale.bodyStyle.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: PharmacySurfaces.darkPanel(),
          child: Row(
            children: [
              Expanded(
                child: _PriceBlock(
                  label: 'سعر الصيدلية',
                  value: CatalogLabels.price(
                    product.pharmacyUnitPrice,
                    product.invoiceCurrency,
                  ),
                ),
              ),
              Expanded(
                child: _PriceBlock(
                  label: 'السعر المقترح للمستهلك',
                  value: CatalogLabels.price(
                    product.consumerUnitPrice,
                    product.invoiceCurrency,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: PharmacySurfaces.card(),
          child: Row(
            children: [
              Expanded(
                child: _Fact(label: 'الباركود', value: product.barcode),
              ),
              Expanded(
                child: _Fact(
                  label: 'حد الطلب',
                  value:
                      '${product.minimumOrderQuantity}–${product.maximumOrderQuantity}',
                ),
              ),
            ],
          ),
        ),
        if (product.limitedQuantity && product.canOrder) ...[
          const SizedBox(height: 8),
          Text(
            'كمية محدودة',
            style: AppTypeScale.labelStyle.copyWith(color: AppColors.warning),
          ),
        ],
        if (product.isOfferInForce) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(AppSpacing.inset),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
              border: Border.all(color: const Color(0xFFB9DDCA)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check, color: AppColors.success, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'عرض فعّال · ${CatalogLabels.offer(product)}',
                    style: AppTypeScale.bodyStyle.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (!product.canOrder)
          Text(
            'هذا المنتج غير متاح',
            key: const Key('catalog-unavailable'),
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
          )
        else if (onSetQuantity != null || onAdd != null)
          _QuantityAdder(
            product: product,
            addedQuantity: addedQuantity,
            onSetQuantity: onSetQuantity,
            onAdd: onAdd,
            onRemove: onRemove,
          ),
      ],
    );
  }
}

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypeScale.captionStyle.copyWith(
            color: const Color(0xFFA7BBB1),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.mint,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.inset,
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: AppTypeScale.labelStyle),
        ],
      ),
    );
  }
}

class _QuantityAdder extends StatefulWidget {
  const _QuantityAdder({
    required this.product,
    required this.addedQuantity,
    this.onSetQuantity,
    this.onAdd,
    this.onRemove,
  });

  final CatalogProduct product;
  final int addedQuantity;
  final ValueChanged<int>? onSetQuantity;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;

  @override
  State<_QuantityAdder> createState() => _QuantityAdderState();
}

class _QuantityAdderState extends State<_QuantityAdder> {
  late int _quantity;
  bool _edited = false;

  @override
  void initState() {
    super.initState();
    _quantity = _startingQuantity();
  }

  @override
  void didUpdateWidget(_QuantityAdder oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool productChanged = oldWidget.product.id != widget.product.id;
    final bool cartChanged = oldWidget.addedQuantity != widget.addedQuantity;
    if (productChanged ||
        (!_edited && cartChanged && widget.addedQuantity > 0)) {
      _edited = false;
      _quantity = _startingQuantity();
    }
  }

  int get _minimum {
    final int minimum = widget.product.minimumOrderQuantity;
    return minimum < 1 ? 1 : minimum;
  }

  int get _maximum {
    final int maximum = widget.product.maximumOrderQuantity;
    return maximum < _minimum ? _minimum : maximum;
  }

  int _startingQuantity() {
    if (widget.addedQuantity > 0) {
      return widget.addedQuantity.clamp(_minimum, _maximum);
    }
    final List<int> presets = buildQuantityPresets(widget.product);
    return presets.isEmpty ? _minimum : presets.first;
  }

  void _select(int quantity) {
    setState(() {
      _edited = true;
      _quantity = quantity.clamp(_minimum, _maximum);
    });
  }

  void _commit() {
    final ValueChanged<int>? onSetQuantity = widget.onSetQuantity;
    if (onSetQuantity != null) {
      onSetQuantity(_quantity);
      return;
    }
    widget.onAdd?.call();
  }

  int get _freeQuantity {
    return widget.product.freeQuantityFor(_quantity, DateTime.now());
  }

  bool get _saved {
    return widget.addedQuantity == _quantity && widget.addedQuantity > 0;
  }

  String get _commitLabel {
    if (!_saved) {
      return 'إضافة $_quantity إلى الفاتورة';
    }
    if (_freeQuantity <= 0) {
      return 'في الفاتورة · $_quantity';
    }
    final String split = CatalogLabels.paidAndFree(
      paidQuantity: _quantity,
      freeQuantity: _freeQuantity,
    );
    return 'في الفاتورة · $split';
  }

  @override
  Widget build(BuildContext context) {
    final List<int> presets = buildQuantityPresets(widget.product);
    final int freeQuantity = _freeQuantity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: PharmacySurfaces.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (presets.isNotEmpty) ...[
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
                const SizedBox(height: 12),
              ],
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
              if (freeQuantity > 0) ...[
                const SizedBox(height: 10),
                Text(
                  CatalogLabels.paidAndFree(
                    paidQuantity: _quantity,
                    freeQuantity: freeQuantity,
                  ),
                  key: const Key('catalog-paid-free'),
                  textAlign: TextAlign.center,
                  style: AppTypeScale.labelStyle.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('catalog-add'),
          onPressed: _commit,
          icon: Icon(_saved ? Icons.check : Icons.add, size: 18),
          label: Text(_commitLabel, textAlign: TextAlign.center),
        ),
        if (widget.addedQuantity > 0 && widget.onRemove != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('catalog-remove'),
            onPressed: widget.onRemove,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('إزالة من الفاتورة'),
          ),
        ],
      ],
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

class _BackButton extends StatelessWidget {
  const _BackButton({required this.label, required this.onPressed});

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
