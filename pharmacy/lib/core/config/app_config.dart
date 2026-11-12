/// Runtime settings for the pharmacy client.
abstract final class AppConfig {
  /// Pharmacy API origin. Override with `--dart-define=API_BASE_URL=...`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  /// Connect and receive timeout for every pharmacy request.
  static const Duration timeout = Duration(seconds: 30);

  /// Route prefix owned by the pharmacy audience.
  static const String pharmacyPrefix = '/pharmacy';
}
