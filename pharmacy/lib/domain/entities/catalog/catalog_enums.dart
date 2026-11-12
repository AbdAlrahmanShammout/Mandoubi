/// The three groups an order is later split into.
enum ProductCategory {
  nationalMedicine('NATIONAL_MEDICINE'),
  foreignMedicine('FOREIGN_MEDICINE'),
  accessory('ACCESSORY');

  const ProductCategory(this.apiValue);

  final String apiValue;

  static ProductCategory? fromApi(String value) {
    for (final ProductCategory category in ProductCategory.values) {
      if (category.apiValue == value) {
        return category;
      }
    }
    return null;
  }
}

/// The unit a pharmacy orders. Free units use the same unit.
enum SaleUnit {
  pack('PACK'),
  box('BOX'),
  sachet('SACHET');

  const SaleUnit(this.apiValue);

  final String apiValue;

  static SaleUnit? fromApi(String value) {
    for (final SaleUnit unit in SaleUnit.values) {
      if (unit.apiValue == value) {
        return unit;
      }
    }
    return null;
  }
}

/// Whether the primary warehouse can fill an order for this product.
enum ProductAvailability {
  available('AVAILABLE'),
  unavailable('UNAVAILABLE');

  const ProductAvailability(this.apiValue);

  final String apiValue;

  static ProductAvailability? fromApi(String value) {
    for (final ProductAvailability availability in ProductAvailability.values) {
      if (availability.apiValue == value) {
        return availability;
      }
    }
    return null;
  }
}

/// Currency stored on the product and later copied onto the invoice.
enum InvoiceCurrency {
  syp('SYP'),
  usd('USD');

  const InvoiceCurrency(this.apiValue);

  final String apiValue;

  static InvoiceCurrency? fromApi(String value) {
    for (final InvoiceCurrency currency in InvoiceCurrency.values) {
      if (currency.apiValue == value) {
        return currency;
      }
    }
    return null;
  }
}

/// Whether the administrator still allows the product to be ordered.
enum ProductStatus {
  active('ACTIVE'),
  disabled('DISABLED');

  const ProductStatus(this.apiValue);

  final String apiValue;

  static ProductStatus? fromApi(String value) {
    for (final ProductStatus status in ProductStatus.values) {
      if (status.apiValue == value) {
        return status;
      }
    }
    return null;
  }
}
