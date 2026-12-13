import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';

/// Where the invoice tab is: editing, confirming, or showing the created order.
enum InvoiceSurface { editing, review, submitted }

/// The working invoice, the submit result, and any message still on screen.
class InvoiceState {
  const InvoiceState({
    this.pharmacyId,
    this.invoice = const WorkingInvoice.empty(),
    this.surface = InvoiceSurface.editing,
    this.isSubmitting = false,
    this.notice,
    this.error,
    this.order,
    this.orderMinimum,
  });

  final int? pharmacyId;
  final WorkingInvoice invoice;
  final InvoiceSurface surface;
  final bool isSubmitting;
  final String? notice;
  final String? error;
  final SubmittedOrder? order;
  final OrderMinimum? orderMinimum;

  int get lineCount => invoice.lineCount;

  /// Copies the state. A clear flag drops that message even when a value is set.
  InvoiceState copyWith({
    int? pharmacyId,
    WorkingInvoice? invoice,
    InvoiceSurface? surface,
    bool? isSubmitting,
    String? notice,
    String? error,
    SubmittedOrder? order,
    OrderMinimum? orderMinimum,
    bool clearNotice = false,
    bool clearError = false,
    bool clearOrder = false,
  }) {
    return InvoiceState(
      pharmacyId: pharmacyId ?? this.pharmacyId,
      invoice: invoice ?? this.invoice,
      surface: surface ?? this.surface,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      notice: clearNotice ? null : notice ?? this.notice,
      error: clearError ? null : error ?? this.error,
      order: clearOrder ? null : order ?? this.order,
      orderMinimum: orderMinimum ?? this.orderMinimum,
    );
  }
}
