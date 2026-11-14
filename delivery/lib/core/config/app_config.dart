/// Runtime settings for the driver client.
abstract final class AppConfig {
  /// API origin. Override with `--dart-define=API_BASE_URL=...`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  /// Connect and receive timeout for every driver request.
  static const Duration timeout = Duration(seconds: 30);

  /// Route prefix owned by the driver audience.
  static const String driverPrefix = '/driver';
}
