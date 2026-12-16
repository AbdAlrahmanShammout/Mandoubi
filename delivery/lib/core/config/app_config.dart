/// Runtime settings for the driver client.
abstract final class AppConfig {
  /// Driver API origin on the dev AWS host. Override with `--dart-define=API_BASE_URL=...`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://13.50.163.197',
  );

  /// Connect and receive timeout for every driver request.
  static const Duration timeout = Duration(seconds: 30);

  /// Route prefix owned by the driver audience.
  static const String driverPrefix = '/driver';
}
