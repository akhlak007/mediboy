import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, List<String>> validationErrors;
  final Object? payload;

  const ApiException(
    this.message, {
    this.statusCode,
    this.validationErrors = const {},
    this.payload,
  });

  factory ApiException.fromDio(DioException error) {
    final data = error.response?.data;
    final status = error.response?.statusCode;
    final validation = <String, List<String>>{};

    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map) {
        for (final entry in errors.entries) {
          final value = entry.value;
          validation[entry.key.toString()] = value is List
              ? value.map((item) => item.toString()).toList()
              : <String>[value.toString()];
        }
      }
    }

    final serverMessage = _messageFrom(data);
    final message = serverMessage ?? _fallbackMessage(error.type, status);
    return ApiException(
      message,
      statusCode: status,
      validationErrors: validation,
      payload: data,
    );
  }

  static String? _messageFrom(Object? data) {
    if (data is String && data.trim().isNotEmpty) return data.trim();
    if (data is! Map) return null;
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      for (final entry in errors.values) {
        if (entry is List && entry.isNotEmpty) {
          final first = entry.first;
          if (first != null && first.toString().trim().isNotEmpty) {
            return first.toString().trim();
          }
        } else if (entry != null && entry.toString().trim().isNotEmpty) {
          return entry.toString().trim();
        }
      }
    }
    for (final key in const ['message', 'error', 'msg', 'detail', 'details']) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static String _fallbackMessage(DioExceptionType type, int? status) {
    if (type == DioExceptionType.connectionTimeout ||
        type == DioExceptionType.receiveTimeout ||
        type == DioExceptionType.sendTimeout) {
      return 'The request timed out. Please try again.';
    }
    if (type == DioExceptionType.connectionError) {
      return 'Unable to connect to Mediboy. Check your internet connection.';
    }
    if (status == 401) return 'Your session has expired. Please sign in again.';
    if (status == 403) return 'You are not allowed to perform this action.';
    if (status == 404) return 'The requested information was not found.';
    if (status != null && status >= 500) {
      return 'Mediboy is temporarily unavailable. Please try again later.';
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  String toString() => message;
}
