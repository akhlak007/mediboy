class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'https://beta-api.mediboy.org/api';
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
}
