import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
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
                onRefresh: () => _refreshOrders(context),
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

class _OrderList extends StatefulWidget {
  const _OrderList({required this.state});

  final OrdersState state;

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final OrdersState state = widget.state;
    final List<PharmacyOrder> visible = state.orders
        .where((PharmacyOrder order) => _matches(order.status))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.orders.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              16,
              AppSpacing.page,
              4,
            ),
            child: _OrderFilters(
              orders: state.orders,
              selected: _filter,
              onSelected: (String value) => setState(() => _filter = value),
            ),
          ),
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              8,
              AppSpacing.page,
              0,
            ),
            child: Text(
              state.error!,
              key: const Key('orders-error'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.danger,
              ),
            ),
          ),
        Expanded(child: _OrderListBody(state: state, orders: visible)),
      ],
    );
  }

  bool _matches(String status) {
    if (_filter == 'all') {
      return true;
    }
    return _bucket(status) == _filter;
  }
}

String _bucket(String status) {
  return switch (status) {
    'READY' || 'ASSIGNED' || 'INCOMPLETE' => 'delivery',
    'COMPLETED' || 'REJECTED' => 'complete',
    _ => 'review',
  };
}

class _OrderListBody extends StatelessWidget {
  const _OrderListBody({required this.state, required this.orders});

  final OrdersState state;
  final List<PharmacyOrder> orders;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (orders.isEmpty) {
      return const _EmptyOrders();
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshOrders(context),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        itemCount: orders.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: 14),
        itemBuilder: (BuildContext context, int index) {
          final PharmacyOrder order = orders[index];
          return OrderSummaryTile(
            order: order,
            onOpen: () => context.read<OrdersBloc>().add(OrderOpened(order.id)),
          );
        },
      ),
    );
  }
}

class _OrderFilters extends StatelessWidget {
  const _OrderFilters({
    required this.orders,
    required this.selected,
    required this.onSelected,
  });

  final List<PharmacyOrder> orders;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final int review = orders
        .where((PharmacyOrder order) => _bucket(order.status) == 'review')
        .length;
    final int delivery = orders
        .where((PharmacyOrder order) => _bucket(order.status) == 'delivery')
        .length;
    final int complete = orders
        .where((PharmacyOrder order) => _bucket(order.status) == 'complete')
        .length;
    final List<(String, String, int)> tabs = [
      ('all', 'الكل', orders.length),
      ('review', 'المراجعة', review),
      ('delivery', 'التوصيل', delivery),
      ('complete', 'مكتملة', complete),
    ];
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEEB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var index = 0; index < tabs.length; index++) ...[
            if (index > 0) const _FilterDivider(),
            Expanded(
              child: _FilterTab(
                label: tabs[index].$2,
                count: tabs[index].$3,
                selected: selected == tabs[index].$1,
                onTap: () => onSelected(tabs[index].$1),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterDivider extends StatelessWidget {
  const _FilterDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: const Color(0xFFC5D0CA),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? AppColors.primary : AppColors.navIdle;
    return Material(
      color: selected ? AppColors.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            children: [
              Text(
                label,
                style: AppTypeScale.captionStyle.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : const Color(0x9EFFFFFF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: AppTypeScale.badgeStyle.copyWith(
                    color: selected ? Colors.white : AppColors.navIdle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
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
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshOrders(context),
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('الطلبات', style: AppTypeScale.labelStyle),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: PharmacySurfaces.darkPanel(accentEdge: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'طلب ${order.id}',
                style: AppTypeScale.pageTitleStyle.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                '${InvoiceLabels.date(order.createdAt)} · ${InvoiceLabels.orderStatus(order.status)}',
                key: const Key('order-detail-status'),
                style: AppTypeScale.bodyStyle.copyWith(color: AppColors.mint),
              ),
              const SizedBox(height: 4),
              Text(
                '${order.pharmacyName} · ${order.invoiceCount} فواتير',
                style: AppTypeScale.captionStyle.copyWith(
                  color: const Color(0xFFA4B7AE),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final InvoiceMoneyTotal total in order.totals)
                    Text(
                      InvoiceLabels.money(total.amount, total.currency),
                      style: AppTypeScale.bodyStyle.copyWith(
                        color: AppColors.mint,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final PharmacyInvoice invoice in order.invoices) ...[
          Material(
            color: AppColors.surface,
            child: InkWell(
              key: Key('order-invoice-${invoice.id}'),
              onTap: () => onOpenInvoice(invoice.id),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.inset),
                decoration: PharmacySurfaces.card(accent: PharmacySurfaces.accent(invoice.category)),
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
      ),
    );
  }
}
