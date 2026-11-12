import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';

/// Product detail. The add action is absent when the product cannot be ordered.
class CatalogProductDetail extends StatelessWidget {
  const CatalogProductDetail({
    required this.product,
    required this.onBack,
    this.onAdd,
    super.key,
  });

  final CatalogProduct product;
  final VoidCallback onBack;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final bool canAdd = product.canOrder && onAdd != null;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        _BackButton(label: 'المنتجات', onPressed: onBack),
        const SizedBox(height: 12),
        Container(
          height: 160,
          alignment: Alignment.center,
          color: AppColors.primarySoft,
          child: CatalogProductImage(imageUrl: product.imageUrl, size: 96),
        ),
        const SizedBox(height: 12),
        Text(
          CatalogLabels.category(product.category),
          style: AppTypeScale.captionStyle.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(product.name, style: AppTypeScale.productTitleStyle),
        const SizedBox(height: 4),
        Text(
          product.manufacturerName,
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        _DetailLine(label: 'المادة الفعالة', value: product.activeIngredient),
        _DetailLine(label: 'الباركود', value: product.barcode),
        _DetailLine(
          label: 'وحدة البيع',
          value: CatalogLabels.saleUnit(product.saleUnit),
        ),
        _DetailLine(
          label: 'سعر الصيدلية',
          value: CatalogLabels.price(
            product.pharmacyUnitPrice,
            product.invoiceCurrency,
          ),
        ),
        _DetailLine(
          label: 'السعر المقترح للمستهلك',
          value: CatalogLabels.price(
            product.consumerUnitPrice,
            product.invoiceCurrency,
          ),
        ),
        _DetailLine(
          label: 'المتوفر',
          value:
              '${product.availableQuantity} ${CatalogLabels.saleUnit(product.saleUnit)}',
        ),
        _DetailLine(
          label: 'حد الطلب',
          value:
              '${product.minimumOrderQuantity}–${product.maximumOrderQuantity}',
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
          Text(
            CatalogLabels.offer(product),
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.warning),
          ),
        ],
        const SizedBox(height: 16),
        if (!product.canOrder)
          Text(
            'هذا المنتج غير متاح',
            key: const Key('catalog-unavailable'),
            style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
          )
        else if (onAdd != null)
          FilledButton(
            key: const Key('catalog-add'),
            onPressed: onAdd,
            child: const Text('أضف إلى الفاتورة'),
          ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTypeScale.bodyStyle)),
        ],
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
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_forward, size: 18),
        label: Text(label, style: AppTypeScale.labelStyle),
      ),
    );
  }
}
