/// Arabic words for the signed-in driver account.
abstract final class DriverLabels {
  static String status(String status) {
    return switch (status) {
      'ACTIVE' => 'نشط',
      'DISABLED' => 'موقوف',
      _ => status,
    };
  }
}
