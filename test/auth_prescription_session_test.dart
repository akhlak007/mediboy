import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/auth/presentation/providers/auth_provider.dart';
import 'package:mediboy/features/prescriptions/presentation/providers/prescription_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'API login token authenticates prescription access and upload',
    () async {
      SharedPreferences.setMockInitialValues({});
      final tokenStore = _MemoryTokenStore();
      final adapter = _MediboyApiAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final container = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(true),
          tokenStoreProvider.overrideWithValue(tokenStore),
          dioProvider.overrideWithValue(dio),
        ],
      );
      addTearDown(container.dispose);

      final auth = container.read(authStateProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      final loggedIn = await auth.login('01616815056', '123456');

      expect(loggedIn, isTrue);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
      expect(tokenStore.value, 'api-token');

      await container.read(prescriptionProvider.notifier).load();

      final prescriptionRequest = adapter.requests.singleWhere(
        (request) => request.path == '/prescription',
      );
      expect(prescriptionRequest.headers['Authorization'], 'Bearer api-token');
      expect(container.read(prescriptionProvider).items.single.id, 'rx-1');

      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'mediboy-prescription-test-',
      );
      addTearDown(() async {
        try {
          await temporaryDirectory.delete(recursive: true);
        } catch (_) {}
      });
      final prescriptionFile = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}doctor-rx.jpg',
      );
      await prescriptionFile.writeAsBytes(const [1, 2, 3]);

      final uploaded = await container
          .read(prescriptionProvider.notifier)
          .upload([prescriptionFile.path]);

      expect(uploaded, isTrue);
      final authenticatedPrescriptionRequests = adapter.requests.where(
        (request) => request.path == '/prescription',
      );
      expect(authenticatedPrescriptionRequests.length, greaterThanOrEqualTo(3));
      expect(
        authenticatedPrescriptionRequests.every(
          (request) => request.headers['Authorization'] == 'Bearer api-token',
        ),
        isTrue,
      );
    },
  );
}

class _MemoryTokenStore implements TokenStore {
  String? value;

  @override
  Future<void> clear() async => value = null;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;
}

class _MediboyApiAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = switch (options.path) {
      '/login' =>
        '{"token":"api-token","user":{"id":6,"firstName":"Test","lastName":"User","phoneNumber":"01616815056"}}',
      '/user/current_wallet' => '{"data":{"balance":0}}',
      '/prescription' =>
        '{"data":[{"id":"rx-1","file_name":"doctor-rx.jpg","file_url":"/uploads/doctor-rx.jpg"}]}',
      _ => '{"success":true}',
    };
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}
