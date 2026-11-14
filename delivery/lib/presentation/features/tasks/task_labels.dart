import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';

/// Arabic words for a delivery stop.
abstract final class TaskLabels {
  static String category(ProductCategory category) {
    return switch (category) {
      ProductCategory.nationalMedicine => 'أدوية وطنية',
      ProductCategory.foreignMedicine => 'أدوية أجنبية',
      ProductCategory.accessory => 'إكسسوارات',
    };
  }

  static String status(String status) {
    return switch (status) {
      'ASSIGNED' => 'تم تعيين سائق',
      'OUT_FOR_DELIVERY' => 'في الطريق',
      'DELIVERED_PAID' => 'تم التسليم والدفع',
      'DELIVERED_UNPAID' => 'تم التسليم دون دفع',
      'NOT_DELIVERED' => 'لم يُسلَّم',
      'PENDING' => 'قيد المراجعة',
      'APPROVED' => 'موافق عليها',
      'REJECTED' => 'مرفوضة',
      'RETURNED_TO_WAREHOUSE' => 'أُعيد إلى المستودع',
      _ => 'قيد المتابعة',
    };
  }

  static String money(MoneyTotal total) {
    final String unit = switch (total.currency) {
      InvoiceCurrency.syp => 'ل.س',
      InvoiceCurrency.usd => 'USD',
    };
    return '${_trimAmount(total.amount)} $unit';
  }

  static String _trimAmount(String amount) {
    if (!amount.contains('.')) {
      return amount;
    }
    final String trimmed = amount
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    return trimmed.isEmpty ? '0' : trimmed;
  }
}
