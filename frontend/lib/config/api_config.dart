/// Single API base address for every NutriWise Flutter service.
/// Chrome on the development PC: defaults to http://127.0.0.1:8000
/// Android emulator: --dart-define=API_BASE_URL=http://10.0.2.2:8000
/// Deployed application: --dart-define=API_BASE_URL=https://api.example.com
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
}
