import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

/// Arabic catalog words. Prices stay in the product's invoice currency.
abstract final class CatalogLabels {
  static String category(ProductCategory category) {
    return switch (category) {
      ProductCategory.nationalMedicine => 'أدوية وطنية',
      ProductCategory.foreignMedicine => 'أدوية أجنبية',
      ProductCategory.accessory => 'إكسسوارات',
    };
  }

  static String categoryNote(ProductCategory category) {
    return switch (category) {
      ProductCategory.nationalMedicine =>
        'تُجمع لاحقاً في فاتورة الأدوية الوطنية',
      ProductCategory.foreignMedicine =>
        'تُجمع لاحقاً في فاتورة الأدوية الأجنبية',
      ProductCategory.accessory => 'تُجمع لاحقاً في فاتورة الإكسسوارات',
    };
  }

  static String currency(InvoiceCurrency currency) {
    return switch (currency) {
      InvoiceCurrency.syp => 'ل.س',
      InvoiceCurrency.usd => 'USD',
    };
  }

  static String price(String amount, InvoiceCurrency currency) {
    final String shown = currency == InvoiceCurrency.syp
        ? _groupWholePounds(amount)
        : _trimAmount(amount);
    return '$shown ${CatalogLabels.currency(currency)}';
  }

  static String offer(CatalogProduct product) {
    return 'اشترِ ${product.offerPaidUnits} واحصل على ${product.offerFreeUnits} مجاناً';
  }

  /// Paid units and the free units that quantity earns on an active offer.
  static String paidAndFree({
    required int paidQuantity,
    required int freeQuantity,
  }) {
    if (freeQuantity <= 0) {
      return '$paidQuantity';
    }
    return '$paidQuantity مدفوع و $freeQuantity مجاني';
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
