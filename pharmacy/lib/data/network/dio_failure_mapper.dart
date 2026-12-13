import 'package:dio/dio.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Turns a Dio error into a failure the interface can show.
Failure mapDioFailure(DioException error, {bool credentials = false}) {
  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout) {
    return const ServerFailure('تعذر الاتصال بالخادم');
  }
  final int? statusCode = error.response?.statusCode;
  if (statusCode == 401) {
    final String? accountMessage = _accountDecisionMessage(error);
    if (accountMessage != null) {
      return UnauthenticatedFailure(accountMessage);
    }
    return UnauthenticatedFailure(
      credentials
          ? 'رقم الموبايل أو كلمة المرور غير صحيحة'
          : 'انتهت الجلسة. سجّل الدخول من جديد',
    );
  }
  return const ServerFailure('تعذر إكمال الطلب');
}

String? _accountDecisionMessage(DioException error) {
  final Object? data = error.response?.data;
  if (data is! Map) {
    return null;
  }
  final Object? code = data['code'];
  final Object? message = data['message'];
  final bool isDecision =
      code == 'ACCOUNT_PENDING' || code == 'ACCOUNT_REJECTED';
  if (!isDecision || message is! String || message.isEmpty) {
    return null;
  }
  return message;
}
