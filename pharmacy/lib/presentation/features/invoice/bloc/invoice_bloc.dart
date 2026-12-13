import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/usecase/invoice/add_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/change_paid_quantity_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/load_order_minimum_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/load_working_invoice_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/remove_invoice_line_use_case.dart';
import 'package:pharmacy/domain/usecase/invoice/submit_invoice_use_case.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_state.dart';

/// Holds the device invoice and the single submit request.
@injectable
class InvoiceBloc extends Bloc<InvoiceEvent, InvoiceState> {
  InvoiceBloc(
    this._loadInvoice,
    this._addLine,
    this._changeQuantity,
    this._removeLine,
    this._submitInvoice,
    this._loadMinimum,
  ) : super(const InvoiceState()) {
    on<InvoiceStarted>(_onStarted);
    on<InvoiceLineAdded>(_onAdded);
    on<InvoiceQuantityChosen>(_onQuantityChosen);
    on<InvoiceQuantityChanged>(_onQuantityChanged);
    on<InvoiceLineRemoved>(_onRemoved);
    on<InvoiceReviewOpened>(_onReviewOpened);
    on<InvoiceReviewClosed>(_onReviewClosed);
    on<InvoiceSubmitRequested>(_onSubmit);
    on<InvoiceNoticeConsumed>(_onNoticeConsumed);
    on<InvoiceReset>(_onReset);
  }

  final LoadWorkingInvoiceUseCase _loadInvoice;
  final AddInvoiceLineUseCase _addLine;
  final ChangePaidQuantityUseCase _changeQuantity;
  final RemoveInvoiceLineUseCase _removeLine;
  final SubmitInvoiceUseCase _submitInvoice;
  final LoadOrderMinimumUseCase _loadMinimum;

  Future<void> _onStarted(
    InvoiceStarted event,
    Emitter<InvoiceState> emit,
  ) async {
    emit(
      state.copyWith(
        pharmacyId: event.pharmacyId,
        surface: InvoiceSurface.editing,
        clearError: true,
        clearNotice: true,
        clearOrder: true,
      ),
    );
    final result = await _loadInvoice(event.pharmacyId);
    final minimumResult = await _loadMinimum();
    OrderMinimum? minimum;
    minimumResult.fold((_) {}, (OrderMinimum loaded) => minimum = loaded);
    result.fold(
      (failure) => emit(
        state.copyWith(error: failure.message, orderMinimum: minimum),
      ),
      (invoice) => emit(
        state.copyWith(
          invoice: invoice,
          clearError: true,
          orderMinimum: minimum,
        ),
      ),
    );
  }

  Future<void> _onAdded(
    InvoiceLineAdded event,
    Emitter<InvoiceState> emit,
  ) async {
    final int? pharmacyId = state.pharmacyId;
    if (pharmacyId == null) {
      return;
    }
    final result = await _addLine(
      pharmacyId: pharmacyId,
      invoice: state.invoice,
      product: event.product,
    );
    result.fold(
      (failure) => emit(state.copyWith(notice: failure.message)),
      (invoice) => emit(
        state.copyWith(invoice: invoice, clearNotice: true, clearError: true),
      ),
    );
  }

  Future<void> _onQuantityChosen(
    InvoiceQuantityChosen event,
    Emitter<InvoiceState> emit,
  ) async {
    final int? pharmacyId = state.pharmacyId;
    if (pharmacyId == null) {
      return;
    }
    WorkingInvoice invoice = state.invoice;
    final bool hasLine = invoice.lines.any(
      (line) => line.product.id == event.product.id,
    );
    if (!hasLine) {
      final added = await _addLine(
        pharmacyId: pharmacyId,
        invoice: invoice,
        product: event.product,
      );
      final bool failed = added.fold((failure) {
        emit(state.copyWith(notice: failure.message));
        return true;
      }, (WorkingInvoice next) {
        invoice = next;
        return false;
      });
      if (failed) {
        return;
      }
    }
    final result = await _changeQuantity(
      pharmacyId: pharmacyId,
      invoice: invoice,
      productId: event.product.id,
      paidQuantity: event.quantity,
    );
    result.fold(
      (failure) => emit(state.copyWith(notice: failure.message)),
      (WorkingInvoice next) => emit(
        state.copyWith(invoice: next, clearNotice: true, clearError: true),
      ),
    );
  }

  Future<void> _onQuantityChanged(
    InvoiceQuantityChanged event,
    Emitter<InvoiceState> emit,
  ) async {
    final int? pharmacyId = state.pharmacyId;
    if (pharmacyId == null) {
      return;
    }
    final result = await _changeQuantity(
      pharmacyId: pharmacyId,
      invoice: state.invoice,
      productId: event.productId,
      paidQuantity: event.paidQuantity,
    );
    result.fold(
      (failure) => emit(state.copyWith(notice: failure.message)),
      (invoice) => emit(state.copyWith(invoice: invoice, clearNotice: true)),
    );
  }

  Future<void> _onRemoved(
    InvoiceLineRemoved event,
    Emitter<InvoiceState> emit,
  ) async {
    final int? pharmacyId = state.pharmacyId;
    if (pharmacyId == null) {
      return;
    }
    final result = await _removeLine(
      pharmacyId: pharmacyId,
      invoice: state.invoice,
      productId: event.productId,
    );
    result.fold(
      (failure) => emit(state.copyWith(notice: failure.message)),
      (invoice) => emit(
        state.copyWith(
          invoice: invoice,
          surface: invoice.isEmpty ? InvoiceSurface.editing : state.surface,
          clearNotice: true,
        ),
      ),
    );
  }

  void _onReviewOpened(InvoiceReviewOpened event, Emitter<InvoiceState> emit) {
    if (state.invoice.isEmpty || state.isSubmitting) {
      return;
    }
    emit(state.copyWith(surface: InvoiceSurface.review, clearError: true));
  }

  void _onReviewClosed(InvoiceReviewClosed event, Emitter<InvoiceState> emit) {
    if (state.isSubmitting) {
      return;
    }
    emit(state.copyWith(surface: InvoiceSurface.editing, clearError: true));
  }

  Future<void> _onSubmit(
    InvoiceSubmitRequested event,
    Emitter<InvoiceState> emit,
  ) async {
    final int? pharmacyId = state.pharmacyId;
    if (pharmacyId == null || state.isSubmitting || state.invoice.isEmpty) {
      return;
    }
    final OrderMinimum? minimum = state.orderMinimum;
    if (minimum != null && !state.invoice.clearsMinimum(minimum)) {
      return;
    }
    final WorkingInvoice invoice = state.invoice;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    final result = await _submitInvoice(
      pharmacyId: pharmacyId,
      invoice: invoice,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          isSubmitting: false,
          surface: InvoiceSurface.review,
          error: failure.message,
        ),
      ),
      (order) => emit(
        state.copyWith(
          isSubmitting: false,
          invoice: const WorkingInvoice.empty(),
          order: order,
          surface: InvoiceSurface.submitted,
          clearError: true,
        ),
      ),
    );
  }

  void _onNoticeConsumed(
    InvoiceNoticeConsumed event,
    Emitter<InvoiceState> emit,
  ) {
    emit(state.copyWith(clearNotice: true));
  }

  void _onReset(InvoiceReset event, Emitter<InvoiceState> emit) {
    emit(
      state.copyWith(
        invoice: const WorkingInvoice.empty(),
        surface: InvoiceSurface.editing,
        clearOrder: true,
        clearError: true,
        clearNotice: true,
      ),
    );
  }
}
