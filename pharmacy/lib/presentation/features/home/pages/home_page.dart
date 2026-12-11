import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/catalog/widgets/catalog_product_image.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_state.dart';

/// Home: the unsent invoice, the newest submitted orders, and most requested.
class HomePage extends StatelessWidget {
  const HomePage({
    required this.onOpenInvoice,
    required this.onOpenOrders,
    this.onOpenProduct,
    super.key,
  });

  final VoidCallback onOpenInvoice;
  final VoidCallback onOpenOrders;
  final ValueChanged<int>? onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final int lineCount = context.select<InvoiceBloc, int>(
      (InvoiceBloc bloc) => bloc.state.lineCount,
    );
    final OrdersState orders = context.watch<OrdersBloc>().state;
    final List<PharmacyOrder> recent = _newest(orders.orders);
    final bool isEmptyHome =
        lineCount == 0 && recent.isEmpty && orders.mostRequested.isEmpty;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshHome(context),
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        if (lineCount > 0)
          _CurrentInvoice(lineCount: lineCount, onOpen: onOpenInvoice)
        else if (isEmptyHome)
          const _EmptyStart(),
        const SizedBox(height: 18),
        _SectionTitle(label: 'الطلبات الحديثة', action: 'عرض الكل', onAction: onOpenOrders),
        if (recent.isEmpty)
          const Text(
            'لا توجد طلبات بعد',
            key: Key('home-orders-empty'),
            style: AppTypeScale.bodyStyle,
          )
        else
          for (final PharmacyOrder order in recent) ...[
            _HomeOrder(order: order, onOpen: onOpenOrders),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 10),
        const _SectionTitle(label: 'الأكثر طلباً', trailing: 'لهذه الصيدلية'),
        if (orders.mostRequested.isEmpty)
          const Text(
            'لا توجد منتجات مطلوبة بعد',
            key: Key('most-requested-empty'),
            style: AppTypeScale.bodyStyle,
          )
        else
          for (final item in orders.mostRequested.items) ...[
            _RankedProduct(
              product: item.product,
              onOpen: onOpenProduct == null
                  ? null
                  : () => onOpenProduct!(item.product.id),
            ),
            const SizedBox(height: 10),
          ],
      ],
      ),
    );
  }

  Future<void> _refreshHome(BuildContext context) {
    final Completer<void> done = Completer<void>();
    context.read<OrdersBloc>().add(OrdersRefreshRequested(done));
    return done.future;
  }

  List<PharmacyOrder> _newest(List<PharmacyOrder> orders) {
    const int limit = 3;
    if (orders.length <= limit) {
      return orders;
    }
    return orders.sublist(0, limit);
  }
}

class _CurrentInvoice extends StatelessWidget {
  const _CurrentInvoice({required this.lineCount, required this.onOpen});

  final int lineCount;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final String unit = lineCount == 1 ? 'منتج' : 'منتجات';
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: PharmacySurfaces.darkPanel(accentEdge: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'الفاتورة غير المرسلة',
                style: TextStyle(
                  color: Color(0xFFB8CCC3),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text.rich(
                TextSpan(
                  text: '$lineCount ',
                  children: [
                    TextSpan(
                      text: unit,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                key: const Key('home-invoice-count'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'محفوظة على هذا الجهاز حتى الإرسال.',
            style: TextStyle(color: Color(0xFF9FB4AC), fontSize: 12),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onOpen,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0x38FFFFFF)),
              backgroundColor: const Color(0x0BFFFFFF),
            ),
            child: const Row(
              children: [
                Text('فتح الفاتورة'),
                Spacer(),
                Icon(Icons.arrow_forward, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStart extends StatelessWidget {
  const _EmptyStart();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('حالة البداية', style: AppTypeScale.labelStyle),
          SizedBox(height: 4),
          Text(
            'لا فاتورة غير مرسلة · لا طلبات · لا منتجات مطلوبة بعد',
            style: AppTypeScale.captionStyle,
          ),
        ],
      ),
    );
  }
}

class _HomeOrder extends StatelessWidget {
  const _HomeOrder({required this.order, required this.onOpen});

  final PharmacyOrder order;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        key: Key('home-order-${order.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: () {
          context.read<OrdersBloc>().add(OrderOpened(order.id));
          onOpen();
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: PharmacySurfaces.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'ORD-${order.id}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypeScale.bodyStyle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _StatusBadge(
                        label: InvoiceLabels.orderStatus(order.status),
                        color: PharmacySurfaces.statusColor(order.status),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${InvoiceLabels.date(order.createdAt)} · ${order.invoiceCount} فواتير',
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final total in order.totals)
                    _MoneyChip(
                      label: InvoiceLabels.money(total.amount, total.currency),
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

class _RankedProduct extends StatelessWidget {
  const _RankedProduct({required this.product, this.onOpen});

  final CatalogProduct product;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final Color accent = PharmacySurfaces.accent(product.category);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        key: Key('most-requested-${product.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: onOpen,
        child: Container(
          decoration: PharmacySurfaces.card(accent: accent),
          child: Row(
            children: [
              Container(
                width: 92,
                height: 108,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: PharmacySurfaces.soft(product.category),
                  borderRadius: const BorderRadiusDirectional.horizontal(
                    start: Radius.circular(AppSpacing.cardRadius),
                  ),
                ),
                child: CatalogProductImage(
                  imageUrl: product.imageUrl,
                  size: 64,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.inset,
                    10,
                    12,
                    10,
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
                        style: AppTypeScale.labelStyle,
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
                      Text(
                        CatalogLabels.price(
                          product.pharmacyUnitPrice,
                          product.invoiceCurrency,
                        ),
                        style: AppTypeScale.bodyStyle.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Icon(Icons.arrow_forward, color: accent, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, this.action, this.trailing, this.onAction});

  final String label;
  final String? action;
  final String? trailing;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypeScale.sectionTitleStyle,
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action!,
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (trailing != null)
            Text(
              trailing!,
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

class _MoneyChip extends StatelessWidget {
  const _MoneyChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypeScale.badgeStyle.copyWith(color: color),
      ),
    );
  }
}
