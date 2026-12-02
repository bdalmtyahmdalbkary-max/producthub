/// Global compile-time configuration for the Flutter client.
class AppConfig {
  AppConfig._();

  /// Base URL of the Laravel API.
  ///
  /// Change it at build time instead of editing this file:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
  ///
  /// Defaults:
  ///   Android emulator -> http://10.0.2.2:8000/api
  ///   iOS simulator / desktop -> http://127.0.0.1:8000/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  static const Duration requestTimeout = Duration(seconds: 20);

  static const Duration splashMinimumDuration = Duration(milliseconds: 1800);
}