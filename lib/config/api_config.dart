class ApiConfig {
  ApiConfig._();

  // Override at runtime with: flutter run --dart-define=API_BASE_URL=http://192.168.x.x:8000
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.100:8000',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  // CPU PaddleOCR + orientation classification can take several seconds per slip
  static const Duration receiveTimeout = Duration(seconds: 45);
}
