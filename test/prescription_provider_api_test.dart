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
