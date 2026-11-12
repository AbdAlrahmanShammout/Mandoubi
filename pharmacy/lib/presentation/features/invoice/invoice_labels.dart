import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/presentation/features/catalog/catalog_labels.dart';

/// Arabic words for the working invoice and the order it creates.
abstract final class InvoiceLabels {
  static const String stockWarning =
      'المستودع الأساسي لا يغطي الكمية المدفوعة والمجانية';
  static const String cannotEdit = 'لا يمكن تعديل الطلب بعد الإرسال';

  static String orderStatus(String status) {
    return switch (status) {
      'PENDING' => 'قيد المراجعة',
      'APPROVED' => 'موافق عليه',
      'PARTIALLY_APPROVED' => 'موافق عليه جزئياً',
      'PARTIALLY_DELIVERED' => 'تم التسليم جزئياً',
      'COMPLETED' => 'مكتمل',
      _ => 'قيد المتابعة',
    };
  }

  static String invoiceStatus(String status) {
    return switch (status) {
      'PENDING' => 'قيد المراجعة',
      'APPROVED' => 'موافق عليها',
      'REJECTED' => 'مرفوضة',
      'ASSIGNED' => 'تم تعيين سائق',
      'OUT_FOR_DELIVERY' => 'في الطريق',
      'DELIVERED_PAID' => 'تم التسليم والدفع',
      'DELIVERED_UNPAID' => 'تم التسليم دون دفع',
      'NOT_DELIVERED' => 'لم يُسلَّم',
      'RETURNED_TO_WAREHOUSE' => 'أُعيد إلى المستودع',
      _ => 'قيد المتابعة',
    };
  }

  static String date(DateTime value) {
    final DateTime local = value.toLocal();
    final String day = local.day.toString().padLeft(2, '0');
    final String month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  static String money(String amount, InvoiceCurrency currency) {
    return CatalogLabels.price(amount, currency);
  }
}
