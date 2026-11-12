import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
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
    super.key,
  });

  final VoidCallback onOpenInvoice;
  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) {
    final int lineCount = context.select<InvoiceBloc, int>(
      (InvoiceBloc bloc) => bloc.state.lineCount,
    );
    final OrdersState orders = context.watch<OrdersBloc>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.all(AppSpacing.page),
          child: Text(
            'الرئيسية',
            key: Key('shell-page-title'),
            style: AppTypeScale.pageTitleStyle,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              const _SectionTitle('الفاتورة الحالية'),
              if (lineCount == 0)
                const Text(
                  'لا توجد فاتورة قيد التجهيز',
                  style: AppTypeScale.bodyStyle,
                )
              else ...[
                Text(
                  '$lineCount منتج في الفاتورة',
                  key: const Key('home-invoice-count'),
                  style: AppTypeScale.bodyStyle,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onOpenInvoice,
                  child: const Text('فتح الفاتورة'),
                ),
              ],
              const SizedBox(height: 16),
              const _SectionTitle('آخر الطلبات'),
              _RecentOrders(
                orders: _newest(orders.orders),
                onOpenOrders: onOpenOrders,
              ),
              const SizedBox(height: 16),
              const _SectionTitle('الأكثر طلباً'),
              _MostRequested(page: orders.mostRequested),
            ],
          ),
        ),
      ],
    );
  }

  List<PharmacyOrder> _newest(List<PharmacyOrder> orders) {
    const int limit = 3;
    if (orders.length <= limit) {
      return orders.reversed.toList();
    }
    return orders.sublist(orders.length - limit).reversed.toList();
  }
}

class _RecentOrders extends StatelessWidget {
  const _RecentOrders({required this.orders, required this.onOpenOrders});

  final List<PharmacyOrder> orders;
  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Text(
        'لا توجد طلبات بعد',
        key: Key('home-orders-empty'),
        style: AppTypeScale.bodyStyle,
      );
    }
    return Column(
      children: [
        for (final PharmacyOrder order in orders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.surface,
              child: InkWell(
                key: Key('home-order-${order.id}'),
                onTap: () {
                  context.read<OrdersBloc>().add(OrderOpened(order.id));
                  onOpenOrders();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'طلب ${order.id} · ${InvoiceLabels.orderStatus(order.status)}',
                    style: AppTypeScale.bodyStyle,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MostRequested extends StatelessWidget {
  const _MostRequested({required this.page});

  final MostRequestedPage page;

  @override
  Widget build(BuildContext context) {
    if (page.isEmpty) {
      return const Text(
        'لا توجد منتجات مطلوبة بعد',
        key: Key('most-requested-empty'),
        style: AppTypeScale.bodyStyle,
      );
    }
    return Column(
      children: [
        for (final item in page.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              key: Key('most-requested-${item.product.id}'),
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.product.name,
                    style: AppTypeScale.bodyStyle.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'طُلب ${item.requestedQuantity} · ${CatalogLabels.price(item.product.pharmacyUnitPrice, item.product.invoiceCurrency)}',
                    style: AppTypeScale.captionStyle.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTypeScale.sectionTitleStyle),
    );
  }
}
