/// The three groups an invoice belongs to.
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
