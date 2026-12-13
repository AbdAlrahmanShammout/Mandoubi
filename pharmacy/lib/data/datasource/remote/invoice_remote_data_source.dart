import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/invoice_api_client.dart';
import 'package:pharmacy/data/dto/invoice/order_minimum_dto.dart';
import 'package:pharmacy/data/dto/invoice/submit_order_request_dto.dart';
import 'package:pharmacy/data/dto/invoice/submitted_order_dto.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';

/// Posts the working invoice. The device does not send free units or prices.
@lazySingleton
class InvoiceRemoteDataSource {
  InvoiceRemoteDataSource(this._client);

  final InvoiceApiClient _client;

  Future<SubmittedOrderDto> submit(WorkingInvoice invoice) {
    return _client.submit(
      SubmitOrderRequestDto(
        items: [
          for (final WorkingInvoiceLine line in invoice.lines)
            SubmitOrderItemDto(
              productId: line.product.id,
              paidQuantity: line.paidQuantity,
            ),
        ],
      ),
    );
  }

  Future<OrderMinimumDto> readMinimum() {
    return _client.readMinimum();
  }
}
