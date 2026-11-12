import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';
import 'package:pharmacy/presentation/features/invoice/invoice_labels.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_state.dart';
import 'package:pharmacy/presentation/features/orders/widgets/invoice_snapshot_view.dart';
import 'package:pharmacy/presentation/features/orders/widgets/order_summary_tile.dart';

/// Orders tab: history, one order, then one invoice. All of it is read-only.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _refreshOrders(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrdersBloc, OrdersState>(
      builder: (BuildContext context, OrdersState state) {
        return PopScope(
          canPop: state.surface == OrdersSurface.list,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop) {
              context.read<OrdersBloc>().add(const OrdersStepBack());
            }
          },
          child: switch (state.surface) {
            OrdersSurface.invoice when _invoice(state) != null =>
              InvoiceSnapshotView(
                invoice: _invoice(state)!,
                onBack: () =>
                    context.read<OrdersBloc>().add(const OrdersStepBack()),
              ),
            OrdersSurface.order when state.order != null => _OrderDetail(
              order: state.order!,
              onBack: () =>
                  context.read<OrdersBloc>().add(const OrdersStepBack()),
              onOpenInvoice: (int id) =>
                  context.read<OrdersBloc>().add(InvoiceOpened(id)),
            ),
            _ => _OrderList(state: state),
          },
        );
      },
    );
  }

  PharmacyInvoice? _invoice(OrdersState state) {
    final int? id = state.invoiceId;
    if (id == null) {
      return null;
    }
    return state.order?.invoiceById(id);
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({required this.state});

  final OrdersState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(
            'الطلبات',
            key: Key('shell-page-title'),
            style: AppTypeScale.pageTitleStyle,
          ),
        ),
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              state.error!,
              key: const Key('orders-error'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
          ),
        Expanded(child: _OrderListBody(state: state)),
      ],
    );
  }
}

class _OrderListBody extends StatelessWidget {
  const _OrderListBody({required this.state});

  final OrdersState state;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.orders.isEmpty) {
      return const _EmptyOrders();
    }
    return RefreshIndicator(
      onRefresh: () => _refreshOrders(context),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        itemCount: state.orders.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: 8),
        itemBuilder: (BuildContext context, int index) {
          final PharmacyOrder order = state.orders[index];
          return OrderSummaryTile(
            order: order,
            onOpen: () => context.read<OrdersBloc>().add(OrderOpened(order.id)),
          );
        },
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _refreshOrders(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        children: const [
          Text(
            'لا توجد طلبات بعد',
            key: Key('orders-empty'),
            style: AppTypeScale.bodyStyle,
          ),
        ],
      ),
    );
  }
}

/// Reloads history. Opening the tab uses this so a just-submitted order appears.
Future<void> _refreshOrders(BuildContext context) {
  final Completer<void> done = Completer<void>();
  context.read<OrdersBloc>().add(OrdersRefreshRequested(done));
  return done.future;
}

class _OrderDetail extends StatelessWidget {
  const _OrderDetail({
    required this.order,
    required this.onBack,
    required this.onOpenInvoice,
  });

  final PharmacyOrder order;
  final VoidCallback onBack;
  final ValueChanged<int> onOpenInvoice;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('الطلبات', style: AppTypeScale.labelStyle),
          ),
        ),
        const SizedBox(height: 8),
        Text('طلب ${order.id}', style: AppTypeScale.pageTitleStyle),
        const SizedBox(height: 4),
        Text(
          order.pharmacyName,
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${InvoiceLabels.date(order.createdAt)} · ${InvoiceLabels.orderStatus(order.status)}',
          key: const Key('order-detail-status'),
          style: AppTypeScale.bodyStyle,
        ),
        const SizedBox(height: 2),
        Text(
          'عدد الفواتير ${order.invoiceCount}',
          style: AppTypeScale.captionStyle,
        ),
        for (final InvoiceMoneyTotal total in order.totals)
          Text(
            InvoiceLabels.money(total.amount, total.currency),
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: 12),
        for (final PharmacyInvoice invoice in order.invoices) ...[
          Material(
            color: AppColors.surface,
            child: InkWell(
              key: Key('order-invoice-${invoice.id}'),
              onTap: () => onOpenInvoice(invoice.id),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      CatalogLabels.category(invoice.category),
                      style: AppTypeScale.bodyStyle.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      InvoiceLabels.invoiceStatus(invoice.status),
                      style: AppTypeScale.captionStyle,
                    ),
                    for (final InvoiceMoneyTotal total in invoice.totals)
                      Text(
                        InvoiceLabels.money(total.amount, total.currency),
                        style: AppTypeScale.captionStyle.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
