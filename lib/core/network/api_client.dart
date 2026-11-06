import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_exception.dart';
import 'token_store.dart';

class ApiClient {
  final Dio dio;
  final TokenStore tokenStore;
  final void Function()? onUnauthorized;

  ApiClient({Dio? dio, required this.tokenStore, this.onUnauthorized})
    : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = ApiConfig.baseUrl
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.receiveTimeout
      ..sendTimeout = ApiConfig.sendTimeout
      ..headers['Accept'] = 'application/json';
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenStore.read();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (options.data is FormData) {
            options.headers.remove('content-type');
            options.headers.remove('Content-Type');
            options.contentType = null;
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final sentAuthorization = error.requestOptions.headers.entries.any(
            (entry) =>
                entry.key.toLowerCase() == 'authorization' &&
                entry.value.toString().trim().isNotEmpty,
          );
          if (error.response?.statusCode == 401 && sentAuthorization) {
            await tokenStore.clear();
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) => _guard(() => dio.get<dynamic>(path, queryParameters: queryParameters));

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) => _guard(
    () => dio.post<dynamic>(path, data: data, queryParameters: queryParameters),
  );

  Future<Response<dynamic>> delete(String path, {Object? data}) =>
      _guard(() => dio.delete<dynamic>(path, data: data));

  Future<Response<dynamic>> _guard(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      final response = await request();
      final data = response.data;
      if (data is Map) {
        final success = data['success'];
        final status = data['status'];
        final failed =
            success == false ||
            status == false ||
            status?.toString().toLowerCase() == 'error';
        if (failed) {
          throw ApiException(
            (data['message'] ??
                    data['error'] ??
                    'The request was unsuccessful.')
                .toString(),
            statusCode: response.statusCode,
            payload: data,
          );
        }
      }
      return response;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
