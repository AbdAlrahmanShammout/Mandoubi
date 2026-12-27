import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';

/// A catalog product limited to the fields the pharmacy is allowed to see.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.barcode,
    required this.manufacturerName,
    required this.activeIngredient,
    this.description = '',
    required this.imageUrl,
    required this.category,
    required this.availability,
    required this.status,
    required this.invoiceCurrency,
    required this.pharmacyUnitPrice,
    required this.consumerUnitPrice,
    required this.minimumOrderQuantity,
    required this.maximumOrderQuantity,
    required this.availableQuantity,
    required this.limitedQuantity,
    required this.offerActive,
    required this.offerPaidUnits,
    required this.offerFreeUnits,
    required this.offerStartsAt,
    required this.offerEndsAt,
  });

  final int id;
  final String name;
  final String barcode;
  final String manufacturerName;
  final String activeIngredient;
  final String description;
  final String? imageUrl;
  final ProductCategory category;
  final ProductAvailability availability;
  final ProductStatus status;
  final InvoiceCurrency invoiceCurrency;
  final String pharmacyUnitPrice;
  final String consumerUnitPrice;
  final int minimumOrderQuantity;
  final int maximumOrderQuantity;
  final int availableQuantity;
  final bool limitedQuantity;
  final bool offerActive;
  final int? offerPaidUnits;
  final int? offerFreeUnits;
  final DateTime? offerStartsAt;
  final DateTime? offerEndsAt;

  /// An unavailable or disabled product stays readable and cannot be ordered.
  bool get canOrder {
    return status == ProductStatus.active &&
        availability == ProductAvailability.available;
  }

  /// The offer counts only while it is active and the clock is inside its window.
  bool isOfferInForceAt(DateTime now) {
    if (!offerActive ||
        offerPaidUnits == null ||
        offerFreeUnits == null ||
        offerStartsAt == null ||
        offerEndsAt == null) {
      return false;
    }
    final DateTime instant = now.toUtc();
    return !instant.isBefore(offerStartsAt!.toUtc()) &&
        !instant.isAfter(offerEndsAt!.toUtc());
  }

  bool get isOfferInForce => isOfferInForceAt(DateTime.now());

  /// Free units earned by [paidQuantity] while the offer is in force at [now].
  int freeQuantityFor(int paidQuantity, DateTime now) {
    if (paidQuantity <= 0 || !isOfferInForceAt(now)) {
      return 0;
    }
    final int paidUnits = offerPaidUnits ?? 0;
    final int freeUnits = offerFreeUnits ?? 0;
    if (paidUnits <= 0 || freeUnits <= 0) {
      return 0;
    }
    return (paidQuantity ~/ paidUnits) * freeUnits;
  }
}
