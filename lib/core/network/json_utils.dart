import 'api_exception.dart';

Map<String, dynamic> asJsonMap(Object? value, {String? context}) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  throw ApiException('Invalid ${context ?? 'server'} response.');
}

List<dynamic> asJsonList(Object? value, {String? context}) {
  if (value is List) return value;
  throw ApiException('Invalid ${context ?? 'server'} response.');
}

Object? unwrapData(Object? value, {String? key}) {
  if (key != null && value is Map && value.containsKey(key)) return value[key];
  if (value is Map && value.containsKey('data')) return value['data'];
  return value;
}

String stringValue(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  return value.toString();
}

double doubleValue(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int intValue(Object? value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

bool boolValue(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final normalized = value?.toString().trim().toLowerCase();
  if (const {'1', 'true', 'yes', 'active'}.contains(normalized)) return true;
  if (const {'0', 'false', 'no', 'inactive'}.contains(normalized)) return false;
  return fallback;
}

/// Parses only explicit boolean representations. Unknown values stay unknown.
bool? strictBoolValue(Object? value) {
  if (value is bool) return value;
  if (value is num) {
    if (value == 1) return true;
    if (value == 0) return false;
    return null;
  }
  final normalized = value?.toString().trim().toLowerCase();
  if (const {'1', 'true', 'yes', 'active'}.contains(normalized)) return true;
  if (const {'0', 'false', 'no', 'inactive'}.contains(normalized)) return false;
  return null;
}
