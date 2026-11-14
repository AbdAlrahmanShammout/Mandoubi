/// Fixed reason required when the goods were not delivered.
enum NonDeliveryReason {
  pharmacyClosed('PHARMACY_CLOSED'),
  paymentUnavailable('PAYMENT_UNAVAILABLE');

  const NonDeliveryReason(this.apiValue);

  final String apiValue;

  /// Returns null when the server sends a reason this app does not know.
  static NonDeliveryReason? fromApi(String value) {
    for (final NonDeliveryReason reason in NonDeliveryReason.values) {
      if (reason.apiValue == value) {
        return reason;
      }
    }
    return null;
  }
}
