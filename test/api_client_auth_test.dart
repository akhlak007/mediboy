import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/api_exception.dart';
import 'package:mediboy/core/network/token_store.dart';

void main() {
  test('tokenless 401 does not publish session expiry', () async {
    final tokenStore = _MemoryTokenStore();
    var expiryEvents = 0;
    final dio = Dio()..httpClientAdapter = _StatusAdapter(401);
    final client = ApiClient(
      dio: dio,
      tokenStore: tokenStore,
      onUnauthorized: () => expiryEvents++,
    );

    await expectLater(
      client.get('/prescription'),
      throwsA(isA<ApiException>()),
    );

    expect(tokenStore.clearCalls, 0);
    expect(expiryEvents, 0);
  });

  test(
    '401 from a bearer-authenticated request publishes session expiry',
    () async {
      final tokenStore = _MemoryTokenStore('expired-token');
      var expiryEvents = 0;
      final dio = Dio()..httpClientAdapter = _StatusAdapter(401);
      final client = ApiClient(
        dio: dio,
        tokenStore: tokenStore,
        onUnauthorized: () => expiryEvents++,
      );

      await expectLater(
        client.get('/userdetails'),
        throwsA(isA<ApiException>()),
      );

      expect(tokenStore.value, isNull);
      expect(tokenStore.clearCalls, 1);
      expect(expiryEvents, 1);
    },
  );
}

class _MemoryTokenStore implements TokenStore {
  String? value;
  int clearCalls = 0;

  _MemoryTokenStore([this.value]);

  @override
  Future<void> clear() async {
    clearCalls++;
    value = null;
  }

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;
}

class _StatusAdapter implements HttpClientAdapter {
  final int statusCode;

  _StatusAdapter(this.statusCode);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '{"message":"Unauthorized"}',
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}
