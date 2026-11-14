/// The one result a driver can store for an assigned invoice.
enum DeliveryResult {
  deliveredPaid('DELIVERED_PAID'),
  deliveredUnpaid('DELIVERED_UNPAID'),
  notDelivered('NOT_DELIVERED');

  const DeliveryResult(this.apiValue);

  final String apiValue;

  /// Returns null when the server sends a result this app does not know.
  static DeliveryResult? fromApi(String value) {
    for (final DeliveryResult result in DeliveryResult.values) {
      if (result.apiValue == value) {
        return result;
      }
    }
    return null;
  }
}
