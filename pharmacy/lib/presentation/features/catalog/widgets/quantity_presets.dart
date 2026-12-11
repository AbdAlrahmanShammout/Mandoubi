import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

/// Preset paid quantities for a product, inside its order limits.
/// When an offer is in force its paid units join the list, so the
/// buyer can pick the exact quantity that earns the free units.
List<int> buildQuantityPresets(CatalogProduct product) {
  const List<int> base = [5, 10, 20, 40, 50, 100, 200];
  final int minimum = product.minimumOrderQuantity < 1
      ? 1
      : product.minimumOrderQuantity;
  final int maximum = product.maximumOrderQuantity < minimum
      ? minimum
      : product.maximumOrderQuantity;
  final int? offerUnits = product.isOfferInForce
      ? product.offerPaidUnits
      : null;
  final Set<int> candidates = {if (offerUnits != null) offerUnits, ...base};
  final List<int> fitting = [
    for (final int preset in candidates)
      if (preset >= minimum && preset <= maximum) preset,
  ]..sort();
  return fitting;
}
