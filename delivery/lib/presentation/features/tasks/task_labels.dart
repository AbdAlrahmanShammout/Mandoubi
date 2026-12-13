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
      'APPROVED' => 'جاهزة للتسليم',
      'REJECTED' => 'مرفوضة',
      'RETURNED_TO_WAREHOUSE' => 'أُعيد إلى المستودع',
      _ => 'قيد المتابعة',
    };
  }

  static String money(MoneyTotal total) {
    final String shown = switch (total.currency) {
      InvoiceCurrency.syp => _groupWholePounds(total.amount),
      InvoiceCurrency.usd => _trimAmount(total.amount),
    };
    final String unit = switch (total.currency) {
      InvoiceCurrency.syp => 'ل.س',
      InvoiceCurrency.usd => 'USD',
    };
    return '$shown $unit';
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

  /// Whole Syrian pounds with a separator every three digits.
  static String _groupWholePounds(String amount) {
    final String plain = amount.replaceAll(',', '').trim();
    final List<String> parts = plain.split('.');
    final String digits = parts.first.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final int whole = int.tryParse(digits.isEmpty ? '0' : digits) ?? 0;
    final String fraction = parts.length > 1 ? parts[1] : '';
    final int cents = fraction.isEmpty
        ? 0
        : int.tryParse('${fraction}00'.substring(0, 2)) ?? 0;
    final String pounds = (cents >= 50 ? whole + 1 : whole).toString();
    final StringBuffer grouped = StringBuffer();
    for (var index = 0; index < pounds.length; index++) {
      final int remaining = pounds.length - index;
      if (index > 0 && remaining % 3 == 0) {
        grouped.write(',');
      }
      grouped.write(pounds[index]);
    }
    return grouped.toString();
  }
}
