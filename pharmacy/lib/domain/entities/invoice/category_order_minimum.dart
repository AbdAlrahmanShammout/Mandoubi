import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';

/// Floors one category invoice must exceed in one of the two currencies.
class CategoryOrderMinimum {
  const CategoryOrderMinimum({
    required this.category,
    required this.minimumSyp,
    required this.minimumUsd,
  });

  final ProductCategory category;
  final String minimumSyp;
  final String minimumUsd;
}
