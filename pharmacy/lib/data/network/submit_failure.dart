import 'package:dio/dio.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/data/network/dio_failure_mapper.dart';

const Set<String> _fixedEnglishMessages = {
  'The product has no primary warehouse',
  'A product can be added once per order',
  'The primary warehouse does not have enough available quantity',
  'This product cannot be ordered',
  'The paid quantity is outside the order limits',
  'The order total is below the minimum',
  'An invoice total is below the minimum',
};

/// Keeps the pharmacy-api submit code, in Arabic, unless the message names more.
Failure mapSubmitFailure(DioException error) {
  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.response?.statusCode == 401) {
    return mapDioFailure(error);
  }
  final Object? data = error.response?.data;
  if (data is! Map) {
    return mapDioFailure(error);
  }
  final String? code = data['code'] is String ? data['code'] as String : null;
  final String? message = data['message'] is String
      ? data['message'] as String
      : null;
  if (message != null &&
      message.isNotEmpty &&
      !_fixedEnglishMessages.contains(message)) {
    return ServerFailure(message);
  }
  final String? arabic = _arabicFor(code);
  if (arabic != null) {
    return ServerFailure(arabic);
  }
  return mapDioFailure(error);
}

String? _arabicFor(String? code) {
  return switch (code) {
    'PRODUCT_NOT_ORDERABLE' => 'هذا المنتج غير متاح للطلب',
    'ORDER_QUANTITY_INVALID' => 'الكمية خارج حد الطلب',
    'INSUFFICIENT_STOCK' =>
      'المستودع الأساسي لا يغطي الكمية المدفوعة والمجانية',
    'PRODUCT_DUPLICATED' => 'المنتج مكرر في الفاتورة',
    'PRIMARY_WAREHOUSE_MISSING' => 'لا يوجد مستودع أساسي لهذا المنتج',
    'RESOURCE_NOT_FOUND' => 'أحد المنتجات لم يعد موجوداً',
    'BAD_USER_INPUT' => 'تحقق من بنود الفاتورة',
    'ORDER_BELOW_MINIMUM' =>
      'لا يمكن إرسال الطلب قبل أن تتجاوز كل فاتورة حدها بالليرة أو بالدولار',
    _ => null,
  };
}
