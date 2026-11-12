import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';

/// One catalog row. An unavailable product stays in the list and cannot be added.
class CatalogProductRow extends StatelessWidget {
  const CatalogProductRow({
    required this.product,
    required this.onOpen,
    this.onAdd,
    super.key,
  });

  final CatalogProduct product;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final bool canAdd = product.canOrder && onAdd != null;
    return Opacity(
      opacity: product.canOrder ? 1 : 0.72,
      child: Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: onOpen,
          child: Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CatalogProductImage(imageUrl: product.imageUrl, size: 56),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypeScale.bodyStyle.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${CatalogLabels.saleUnit(product.saleUnit)} · ${product.barcode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypeScale.captionStyle.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            CatalogLabels.price(
                              product.pharmacyUnitPrice,
                              product.invoiceCurrency,
                            ),
                            style: AppTypeScale.bodyStyle.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (product.limitedQuantity && product.canOrder)
                            const _CatalogBadge(
                              label: 'كمية محدودة',
                              color: AppColors.warning,
                              background: AppColors.warningSoft,
                            ),
                          if (product.isOfferInForce)
                            _CatalogBadge(
                              label: CatalogLabels.offer(product),
                              color: AppColors.warning,
                              background: AppColors.warningSoft,
                            ),
                        ],
                      ),
                      if (!product.canOrder) ...[
                        const SizedBox(height: 4),
                        Text(
                          'هذا المنتج غير متاح',
                          key: const Key('catalog-unavailable'),
                          style: AppTypeScale.captionStyle.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (canAdd)
                  IconButton(
                    key: const Key('catalog-add'),
                    tooltip: 'أضف إلى الفاتورة',
                    onPressed: onAdd,
                    icon: const Icon(
                      Icons.add,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: AppColors.primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogBadge extends StatelessWidget {
  const _CatalogBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      color: background,
      child: Text(label, style: AppTypeScale.badgeStyle.copyWith(color: color)),
    );
  }
}
