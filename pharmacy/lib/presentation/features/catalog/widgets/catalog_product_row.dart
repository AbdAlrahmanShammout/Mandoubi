import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';

/// One catalog card. An unavailable product stays visible and cannot be added.
class CatalogProductRow extends StatelessWidget {
  const CatalogProductRow({
    required this.product,
    required this.onOpen,
    this.onAdd,
    this.onRemove,
    this.addedQuantity = 0,
    super.key,
  });

  final CatalogProduct product;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;

  /// Paid quantity already on the invoice, shown on the add control.
  final int addedQuantity;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(product.category);
    return Opacity(
      opacity: product.canOrder ? 1 : 0.72,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Container(
            decoration: PharmacySurfaces.card(accent: accent),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Visual(product: product),
                  Expanded(
                    child: _Copy(
                      product: product,
                      accent: accent,
                      onAdd: onAdd,
                      onRemove: onRemove,
                      addedQuantity: addedQuantity,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddControl extends StatelessWidget {
  const _AddControl({
    required this.accent,
    required this.addedQuantity,
    required this.onPressed,
  });

  final Color accent;
  final int addedQuantity;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final bool hasQuantity = addedQuantity > 0;
    return Material(
      key: const Key('catalog-add'),
      color: hasQuantity ? accent.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          alignment: Alignment.center,
          child: hasQuantity
              ? Text(
                  '$addedQuantity',
                  style: AppTypeScale.labelStyle.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : Icon(Icons.add, color: accent, size: 20),
        ),
      ),
    );
  }
}

class _OfferChip extends StatelessWidget {
  const _OfferChip({required this.product});

  final CatalogProduct product;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        key: const Key('catalog-offer'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        ),
        child: Text(
          'عرض: اشترِ ${product.offerPaidUnits} واحصل على ${product.offerFreeUnits} مجاناً',
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.warning,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _Visual extends StatelessWidget {
  const _Visual({required this.product});

  final CatalogProduct product;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: PharmacySurfaces.soft(product.category),
        borderRadius: const BorderRadiusDirectional.horizontal(
          start: Radius.circular(AppSpacing.cardRadius),
        ),
      ),
      child: CatalogProductImage(imageUrl: product.imageUrl, size: 58),
    );
  }
}

class _Copy extends StatelessWidget {
  const _Copy({
    required this.product,
    required this.accent,
    required this.onAdd,
    required this.onRemove,
    required this.addedQuantity,
  });

  final CatalogProduct product;
  final Color accent;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;
  final int addedQuantity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.inset,
        8,
        12,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            CatalogLabels.category(product.category),
            style: AppTypeScale.badgeStyle.copyWith(color: accent),
          ),
          const SizedBox(height: 2),
          Text(
            product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            product.activeIngredient,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  CatalogLabels.price(
                    product.pharmacyUnitPrice,
                    product.invoiceCurrency,
                  ),
                  style: AppTypeScale.bodyStyle.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (addedQuantity > 0 && onRemove != null)
                TextButton.icon(
                  key: const Key('catalog-remove'),
                  onPressed: onRemove,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    textStyle: AppTypeScale.labelStyle,
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('إزالة'),
                ),
              if (onAdd != null)
                _AddControl(
                  accent: accent,
                  addedQuantity: addedQuantity,
                  onPressed: onAdd!,
                )
              else
                Icon(Icons.arrow_forward, color: accent, size: 18),
            ],
          ),
          if (product.isOfferInForce) ...[
            const SizedBox(height: 6),
            _OfferChip(product: product),
          ],
          if (!product.canOrder) ...[
            const SizedBox(height: 4),
            Text(
              'هذا المنتج غير متاح',
              key: const Key('catalog-unavailable'),
              style: AppTypeScale.captionStyle.copyWith(color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
  }
}
