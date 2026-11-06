import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/address/data/address_api_service.dart';
import 'package:mediboy/features/address/presentation/providers/address_provider.dart';

void main() {
  test(
    'address cascade loads every dropdown and zone from public APIs',
    () async {
      final requests = <String>[];
      final dio = Dio();
      final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options.path);
            final data = switch (options.path) {
              '/user/divisions' => {
                'divisions': [
                  {'id': 10, 'name': 'Dhaka'},
                ],
              },
              '/user/districts/10' => {
                'districts': [
                  {'id': 20, 'name': 'Narayanganj'},
                ],
              },
              '/user/thanas/20' => {
                'thanas': [
                  {'id': 30, 'name': 'Fatullah'},
                ],
              },
              '/user/areas/30' => {
                'areas': [
                  {'id': 40, 'name': 'Wapdarpull-Fakira'},
                ],
              },
              '/user/zone_map/40' => {
                'zone_map': {'area_id': 40, 'zone_id': 50},
              },
              _ => throw StateError('Unexpected request: ${options.path}'),
            };
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: data,
              ),
            );
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [
          publicAddressApiServiceProvider.overrideWithValue(
            AddressApiService(client),
          ),
        ],
      );
      addTearDown(container.dispose);

      final loaded = Completer<void>();
      container.listen<AddressCascadeState>(addressCascadeProvider, (_, next) {
        if (!next.isLoadingDivisions && next.divisions.isNotEmpty) {
          if (!loaded.isCompleted) loaded.complete();
        }
      }, fireImmediately: true);
      await loaded.future;

      final notifier = container.read(addressCascadeProvider.notifier);
      await notifier.selectDivision('10');
      await notifier.selectDistrict('20');
      await notifier.selectThana('30');
      await notifier.selectArea('40');

      final state = container.read(addressCascadeProvider);
      expect(requests, [
        '/user/divisions',
        '/user/districts/10',
        '/user/thanas/20',
        '/user/areas/30',
        '/user/zone_map/40',
      ]);
      expect(state.divisions.single.name, 'Dhaka');
      expect(state.districts.single.name, 'Narayanganj');
      expect(state.thanas.single.name, 'Fatullah');
      expect(state.areas.single.name, 'Wapdarpull-Fakira');
      expect(state.selectedZoneId, '50');
    },
  );

  test('late district response cannot overwrite a newer division', () async {
    final firstDistricts = Completer<Map<String, dynamic>>();
    final dio = Dio();
    final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == '/user/divisions') {
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'divisions': [
                    {'id': 1, 'name': 'First'},
                    {'id': 2, 'name': 'Second'},
                  ],
                },
              ),
            );
            return;
          }
          if (options.path == '/user/districts/1') {
            firstDistricts.future.then(
              (data) => handler.resolve(
                Response<dynamic>(
                  requestOptions: options,
                  statusCode: 200,
                  data: data,
                ),
              ),
            );
            return;
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: {
                'districts': [
                  {'id': 22, 'name': 'Current District'},
                ],
              },
            ),
          );
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [
        publicAddressApiServiceProvider.overrideWithValue(
          AddressApiService(client),
        ),
      ],
    );
    addTearDown(container.dispose);
    await _waitFor(
      container,
      (state) => !state.isLoadingDivisions && state.divisions.isNotEmpty,
    );

    final notifier = container.read(addressCascadeProvider.notifier);
    final staleRequest = notifier.selectDivision('1');
    await Future<void>.delayed(Duration.zero);
    await notifier.selectDivision('2');
    firstDistricts.complete({
      'districts': [
        {'id': 11, 'name': 'Stale District'},
      ],
    });
    await staleRequest;

    final state = container.read(addressCascadeProvider);
    expect(state.selectedDivision, '2');
    expect(state.districts.single.name, 'Current District');
  });

  test('failed divisions request exposes a working retry', () async {
    var attempts = 0;
    final dio = Dio();
    final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          attempts++;
          if (attempts == 1) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            );
            return;
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: {
                'divisions': [
                  {'id': 1, 'name': 'Dhaka'},
                ],
              },
            ),
          );
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [
        publicAddressApiServiceProvider.overrideWithValue(
          AddressApiService(client),
        ),
      ],
    );
    addTearDown(container.dispose);
    await _waitFor(
      container,
      (state) => state.failure == AddressCascadeFailure.divisions,
    );

    await container.read(addressCascadeProvider.notifier).retry();

    final state = container.read(addressCascadeProvider);
    expect(attempts, 2);
    expect(state.failure, isNull);
    expect(state.divisions.single.name, 'Dhaka');
  });
}

Future<void> _waitFor(
  ProviderContainer container,
  bool Function(AddressCascadeState state) condition,
) async {
  if (condition(container.read(addressCascadeProvider))) return;
  final completer = Completer<void>();
  container.listen<AddressCascadeState>(addressCascadeProvider, (_, next) {
    if (condition(next) && !completer.isCompleted) completer.complete();
  });
  await completer.future;
}
