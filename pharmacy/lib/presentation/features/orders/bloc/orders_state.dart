import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';

/// List, one order, or one invoice. Nothing here can be edited.
enum OrdersSurface { list, order, invoice }

/// Submitted orders, the open order, and the most-requested page for home.
class OrdersState {
  const OrdersState({
    this.orders = const [],
    this.mostRequested = const MostRequestedPage.empty(),
    this.order,
    this.invoiceId,
    this.surface = OrdersSurface.list,
    this.isLoading = false,
    this.error,
  });

  final List<PharmacyOrder> orders;
  final MostRequestedPage mostRequested;
  final PharmacyOrder? order;
  final int? invoiceId;
  final OrdersSurface surface;
  final bool isLoading;
  final String? error;

  OrdersState copyWith({
    List<PharmacyOrder>? orders,
    MostRequestedPage? mostRequested,
    PharmacyOrder? order,
    int? invoiceId,
    OrdersSurface? surface,
    bool? isLoading,
    String? error,
    bool clearOrder = false,
    bool clearInvoice = false,
    bool clearError = false,
  }) {
    return OrdersState(
      orders: orders ?? this.orders,
      mostRequested: mostRequested ?? this.mostRequested,
      order: clearOrder ? null : order ?? this.order,
      invoiceId: clearInvoice ? null : invoiceId ?? this.invoiceId,
      surface: surface ?? this.surface,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}
