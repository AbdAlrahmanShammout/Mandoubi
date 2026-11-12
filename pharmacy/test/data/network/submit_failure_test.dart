import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/data/network/submit_failure.dart';

void main() {
  test('a known submit code is shown in Arabic', () {
    final DioException error = _error(
      code: 'INSUFFICIENT_STOCK',
      message: 'The primary warehouse does not have enough available quantity',
    );
    expect(
      mapSubmitFailure(error).message,
      'المستودع الأساسي لا يغطي الكمية المدفوعة والمجانية',
    );
  });

  test('a server message that adds a product name is kept', () {
    final DioException error = _error(
      code: 'PRODUCT_NOT_ORDERABLE',
      message: 'باراسيتامول 500 cannot be ordered',
    );
    expect(
      mapSubmitFailure(error).message,
      'باراسيتامول 500 cannot be ordered',
    );
  });
}

DioException _error({required String code, required String message}) {
  final RequestOptions options = RequestOptions(path: '/pharmacy/orders');
  return DioException(
    requestOptions: options,
    response: Response<Map<String, Object>>(
      requestOptions: options,
      statusCode: 400,
      data: {'code': code, 'message': message, 'statusCode': 400},
    ),
  );
}
