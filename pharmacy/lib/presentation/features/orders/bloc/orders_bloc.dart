import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/usecase/orders/list_most_requested_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/list_orders_use_case.dart';
import 'package:pharmacy/domain/usecase/orders/read_order_use_case.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_state.dart';

/// Reads submitted orders. It never edits or cancels them.
@injectable
class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc(this._listOrders, this._readOrder, this._listMostRequested)
    : super(const OrdersState()) {
    on<OrdersStarted>(_onLoad);
    on<OrdersRefreshRequested>(_onRefresh);
    on<OrderOpened>(_onOpenOrder);
    on<InvoiceOpened>(_onOpenInvoice);
    on<OrdersInvoiceTargeted>(_onTargetInvoice);
    on<OrdersStepBack>(_onBack);
  }

  final ListOrdersUseCase _listOrders;
  final ReadOrderUseCase _readOrder;
  final ListMostRequestedUseCase _listMostRequested;
  static const int homeRequestLimit = 5;

  Future<void> _onLoad(OrdersStarted event, Emitter<OrdersState> emit) {
    return _load(emit);
  }

  Future<void> _onRefresh(
    OrdersRefreshRequested event,
    Emitter<OrdersState> emit,
  ) async {
    try {
      await _load(emit);
      final int? openId = state.order?.id;
      if (openId == null) {
        return;
      }
      final result = await _readOrder(openId);
      result.fold(
        (Failure failure) => emit(
          state.copyWith(isLoading: false, error: failure.message),
        ),
        (PharmacyOrder order) => emit(
          state.copyWith(isLoading: false, order: order, clearError: true),
        ),
      );
    } finally {
      if (!event.done.isCompleted) {
        event.done.complete();
      }
    }
  }

  Future<void> _load(Emitter<OrdersState> emit) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final ordersResult = await _listOrders();
    final requestedResult = await _listMostRequested(limit: homeRequestLimit);
    final Failure? failure = ordersResult.fold(
      (Failure error) => error,
      (_) => requestedResult.fold((Failure error) => error, (_) => null),
    );
    final List<PharmacyOrder> orders = ordersResult.fold(
      (_) => state.orders,
      (List<PharmacyOrder> loaded) => loaded,
    );
    final MostRequestedPage requested = requestedResult.fold(
      (_) => state.mostRequested,
      (MostRequestedPage page) => page,
    );
    emit(
      state.copyWith(
        isLoading: false,
        orders: orders,
        mostRequested: requested,
        error: failure?.message,
        clearError: failure == null,
      ),
    );
  }

  Future<void> _onOpenOrder(
    OrderOpened event,
    Emitter<OrdersState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _readOrder(event.id);
    result.fold(
      (Failure failure) =>
          emit(state.copyWith(isLoading: false, error: failure.message)),
      (PharmacyOrder order) => emit(
        state.copyWith(
          isLoading: false,
          order: order,
          surface: OrdersSurface.order,
          clearInvoice: true,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onTargetInvoice(
    OrdersInvoiceTargeted event,
    Emitter<OrdersState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _readOrder(event.orderId);
    result.fold(
      (Failure failure) =>
          emit(state.copyWith(isLoading: false, error: failure.message)),
      (PharmacyOrder order) {
        if (order.invoiceById(event.invoiceId) == null) {
          emit(
            state.copyWith(isLoading: false, error: 'تعذر فتح الفاتورة'),
          );
          return;
        }
        emit(
          state.copyWith(
            isLoading: false,
            order: order,
            invoiceId: event.invoiceId,
            surface: OrdersSurface.invoice,
            clearError: true,
          ),
        );
      },
    );
  }

  void _onOpenInvoice(InvoiceOpened event, Emitter<OrdersState> emit) {
    if (state.order?.invoiceById(event.id) == null) {
      return;
    }
    emit(
      state.copyWith(
        surface: OrdersSurface.invoice,
        invoiceId: event.id,
        clearError: true,
      ),
    );
  }

  void _onBack(OrdersStepBack event, Emitter<OrdersState> emit) {
    if (state.surface == OrdersSurface.invoice) {
      emit(state.copyWith(surface: OrdersSurface.order, clearInvoice: true));
      return;
    }
    emit(
      state.copyWith(
        surface: OrdersSurface.list,
        clearOrder: true,
        clearInvoice: true,
      ),
    );
  }
}
