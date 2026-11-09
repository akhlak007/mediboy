import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/prescriptions/data/prescription_api_service.dart';
import 'package:mediboy/features/prescriptions/presentation/providers/prescription_provider.dart';

void main() {
  test('server prescription media field maps to a visible image URL', () {
    final record = PrescriptionRecord.fromJson(const {
      'id': 91,
      'prescription': 'storage/prescriptions/doctor-rx.jpg',
    });

    expect(record.id, '91');
    expect(record.fileName, 'doctor-rx.jpg');
    expect(
      record.fileUrl,
      'https://beta-api.mediboy.org/storage/prescriptions/doctor-rx.jpg',
    );

    final bareRecord = PrescriptionRecord.fromJson(const {
      'id': 92,
      'prescription': '877_1793032797.png',
    });
    expect(bareRecord.id, '92');
    expect(bareRecord.fileName, '877_1793032797.png');
    expect(
      bareRecord.fileUrl,
      'https://beta-api.mediboy.org/storage/prescriptions/877_1793032797.png',
    );
  });

  test(
    'upload and select uses the API and keeps the server record selected',
    () async {
      final service = _FakePrescriptionApiService();
      final container = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(true),
          prescriptionApiServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      final success = await container
          .read(prescriptionProvider.notifier)
          .upload(const [r'C:\files\doctor-rx.jpg'], select: true);

      expect(success, isTrue);
      expect(service.uploadAndSelectCalls, 1);
      expect(service.uploadCalls, 0);
      expect(container.read(prescriptionProvider).items.single.id, 'rx-22');
      expect(
        container.read(prescriptionProvider).selectedValues,
        contains('doctor-rx.jpg'),
      );
    },
  );

  test('load and delete use the prescription API', () async {
    final service = _FakePrescriptionApiService();
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        prescriptionApiServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    await container.read(prescriptionProvider.notifier).load();
    expect(container.read(prescriptionProvider).items.single.id, 'rx-22');

    final deleted = await container
        .read(prescriptionProvider.notifier)
        .delete('rx-22');
    expect(deleted, isTrue);
    expect(service.deletedId, 'rx-22');
    expect(container.read(prescriptionProvider).items, isEmpty);
  });

  test(
    'generic upload success selects the matching refreshed API record',
    () async {
      final service = _FakePrescriptionApiService(genericUploadResponse: true);
      final container = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(true),
          prescriptionApiServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      final success = await container
          .read(prescriptionProvider.notifier)
          .upload(const [r'C:\files\doctor-rx.jpg'], select: true);

      expect(success, isTrue);
      expect(container.read(prescriptionProvider).items.single.id, 'rx-22');
      expect(container.read(prescriptionProvider).selectedValues, [
        'doctor-rx.jpg',
      ]);
      expect(
        container.read(prescriptionProvider).selectedValues,
        isNot(contains('')),
      );
    },
  );

  test('clearSelection, deselect, and toggle manage prescription state', () async {
    final service = _FakePrescriptionApiService();
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        prescriptionApiServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    // Initial load
    await container.read(prescriptionProvider.notifier).load();
    expect(container.read(prescriptionProvider).items.length, 1);
    expect(container.read(prescriptionProvider).selectedValues, isEmpty);

    // Toggle on
    container.read(prescriptionProvider.notifier).toggle('rx-22');
    expect(container.read(prescriptionProvider).selectedValues, ['doctor-rx.jpg']);

    // Toggle off
    container.read(prescriptionProvider.notifier).toggle('rx-22');
    expect(container.read(prescriptionProvider).selectedValues, isEmpty);

    // Select again then deselect by filename
    container.read(prescriptionProvider.notifier).toggle('rx-22');
    expect(container.read(prescriptionProvider).selectedValues, ['doctor-rx.jpg']);
    container.read(prescriptionProvider.notifier).deselect('doctor-rx.jpg');
    expect(container.read(prescriptionProvider).selectedValues, isEmpty);

    // Select again then clearSelection
    container.read(prescriptionProvider.notifier).toggle('rx-22');
    expect(container.read(prescriptionProvider).selectedValues, ['doctor-rx.jpg']);
    container.read(prescriptionProvider.notifier).clearSelection();
    expect(container.read(prescriptionProvider).selectedValues, isEmpty);
  });

  test('upload routes to upload() when isCheckout is false (API #34)', () async {
    final service = _FakePrescriptionApiService();
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        prescriptionApiServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    final success = await container
        .read(prescriptionProvider.notifier)
        .upload(const [r'C:\files\doctor-rx.jpg'], select: true, isCheckout: false);

    expect(success, isTrue);
    expect(service.uploadCalls, 1);
    expect(service.uploadAndSelectCalls, 0);
  });

  test('upload routes to uploadAndSelect() when isCheckout is true (API #38)', () async {
    final service = _FakePrescriptionApiService();
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        prescriptionApiServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    final success = await container
        .read(prescriptionProvider.notifier)
        .upload(const [r'C:\files\doctor-rx.jpg'], select: true, isCheckout: true);

    expect(success, isTrue);
    expect(service.uploadCalls, 0);
    expect(service.uploadAndSelectCalls, 1);
  });

  test('PrescriptionApiService.upload builds Files[0], Files[1] for API #34', () async {
    final dir = await Directory.systemTemp.createTemp('rx_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file1 = File('${dir.path}/rx1.jpg')..writeAsBytesSync([1, 2, 3]);
    final file2 = File('${dir.path}/rx2.png')..writeAsBytesSync([4, 5, 6]);

    FormData? capturedForm;
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.data is FormData) {
            capturedForm = options.data as FormData;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              data: {'success': true, 'data': []},
              statusCode: 200,
            ),
          );
        },
      ),
    );
    final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
    final service = PrescriptionApiService(client);

    await service.upload([file1.path, file2.path]);
    expect(capturedForm, isNotNull);
    final fieldNames = capturedForm!.files.map((e) => e.key).toList();
    expect(fieldNames, contains('Files[0]'));
    expect(fieldNames, contains('Files[1]'));
    expect(fieldNames, contains('files[0]'));
    expect(fieldNames, contains('files[1]'));
  });

  test('PrescriptionApiService.uploadAndSelect builds file, prescription, and Files[0] for API #38', () async {
    final dir = await Directory.systemTemp.createTemp('rx_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/rx_checkout.png')..writeAsBytesSync([1, 2, 3]);

    FormData? capturedForm;
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.data is FormData) {
            capturedForm = options.data as FormData;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              data: {'success': true, 'data': []},
              statusCode: 200,
            ),
          );
        },
      ),
    );
    final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
    final service = PrescriptionApiService(client);

    await service.uploadAndSelect([file.path]);
    expect(capturedForm, isNotNull);
    final fieldNames = capturedForm!.files.map((e) => e.key).toList();
    expect(fieldNames, contains('file'));
    expect(fieldNames, contains('prescription'));
    expect(fieldNames, contains('Files[0]'));
  });

  test('prescriptions are always sorted in id DESC order', () async {
    final service = _FakeMultiPrescriptionApiService();
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        prescriptionApiServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    await container.read(prescriptionProvider.notifier).load();

    final ids = container
        .read(prescriptionProvider)
        .items
        .map((p) => p.id)
        .toList();
    expect(ids, ['105', '20', '3', '1']);
  });
}

class _FakeMultiPrescriptionApiService extends PrescriptionApiService {
  _FakeMultiPrescriptionApiService()
    : super(ApiClient(tokenStore: const NoTokenStore()));

  @override
  Future<List<Map<String, dynamic>>> prescriptions() async => const [
    {'id': '1', 'name': 'rx1.png'},
    {'id': '20', 'name': 'rx20.png'},
    {'id': '3', 'name': 'rx3.png'},
    {'id': '105', 'name': 'rx105.png'},
  ];
}

class _FakePrescriptionApiService extends PrescriptionApiService {
  final bool genericUploadResponse;

  _FakePrescriptionApiService({this.genericUploadResponse = false})
    : super(ApiClient(tokenStore: const NoTokenStore()));

  int uploadCalls = 0;
  int uploadAndSelectCalls = 0;
  String? deletedId;

  static const record = {
    'id': 'rx-22',
    'file_name': 'doctor-rx.jpg',
    'file_url': '/uploads/prescriptions/doctor-rx.jpg',
  };

  @override
  Future<List<Map<String, dynamic>>> prescriptions() async => [record];

  @override
  Future<Map<String, dynamic>> upload(List<String> filePaths) async {
    uploadCalls++;
    return const {
      'data': {
        'prescriptions': [record],
      },
    };
  }

  @override
  Future<Map<String, dynamic>> uploadAndSelect(List<String> filePaths) async {
    uploadAndSelectCalls++;
    if (genericUploadResponse) return const {'success': true};
    return const {
      'data': {
        'prescriptions': [record],
      },
    };
  }

  @override
  Future<void> deletePrescription(String id) async {
    deletedId = id;
  }
}
