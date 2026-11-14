/// Lengths accepted by `POST /driver/deliveries/:invoiceId/result`.
abstract final class DeliveryTextLimits {
  static const int recipientNameMinLength = 2;
  static const int recipientNameMaxLength = 120;
  static const int noteMaxLength = 500;
}
