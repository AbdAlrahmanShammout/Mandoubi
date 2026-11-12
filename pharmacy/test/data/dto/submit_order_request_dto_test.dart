import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/data/dto/invoice/submit_order_request_dto.dart';
import 'package:pharmacy/data/dto/invoice/submitted_order_dto.dart';

void main() {
  test('submit sends product id and paid quantity only', () {
    final Map<String, dynamic> json = const SubmitOrderRequestDto(
      items: [SubmitOrderItemDto(productId: 4, paidQuantity: 2)],
    ).toJson();
    expect(json, {
      'items': [
        {'productId': 4, 'paidQuantity': 2},
      ],
    });
  });

  test('the created order keeps each category invoice', () {
    final SubmittedOrderDto order = SubmittedOrderDto.fromJson({
      'id': 9,
      'pharmacyId': 3,
      'pharmacyName': 'الشفاء',
      'status': 'PENDING',
      'invoiceCount': 1,
      'totals': [
        {'currency': 'SYP', 'amount': '15000.00'},
      ],
      'invoices': [
        {
          'id': 4,
          'orderId': 9,
          'category': 'NATIONAL_MEDICINE',
          'status': 'PENDING',
          'rejectionReasonId': null,
          'items': [],
          'totals': [
            {'currency': 'SYP', 'amount': '15000.00'},
          ],
          'createdAt': '2026-11-13T00:00:00.000Z',
          'updatedAt': '2026-11-13T00:00:00.000Z',
        },
      ],
      'createdAt': '2026-11-13T00:00:00.000Z',
      'updatedAt': '2026-11-13T00:00:00.000Z',
    });
    expect(order.toEntity().invoices.single.category.name, 'nationalMedicine');
    expect(order.toEntity().invoiceCount, 1);
  });
}
