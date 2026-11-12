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
    return UnauthenticatedFailure(
      credentials
          ? 'رقم الموبايل أو كلمة المرور غير صحيحة'
          : 'انتهت الجلسة. سجّل الدخول من جديد',
    );
  }
  return const ServerFailure('تعذر إكمال الطلب');
}
