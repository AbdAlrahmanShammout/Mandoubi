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

  static String saleUnit(SaleUnit unit) {
    return switch (unit) {
      SaleUnit.pack => 'عبوة',
      SaleUnit.box => 'علبة',
      SaleUnit.sachet => 'ظرف',
    };
  }

  static String currency(InvoiceCurrency currency) {
    return switch (currency) {
      InvoiceCurrency.syp => 'ل.س',
      InvoiceCurrency.usd => 'USD',
    };
  }

  static String price(String amount, InvoiceCurrency currency) {
    return '${_trimAmount(amount)} ${CatalogLabels.currency(currency)}';
  }

  static String offer(CatalogProduct product) {
    return 'اشترِ ${product.offerPaidUnits} واحصل على ${product.offerFreeUnits} مجاناً';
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
