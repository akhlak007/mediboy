import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/auth/domain/models/user_model.dart';
import 'package:mediboy/features/auth/presentation/providers/auth_provider.dart';
import 'package:mediboy/features/prescriptions/presentation/providers/prescription_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'prescription upload is stored locally without an API request',
    () async {
      SharedPreferences.setMockInitialValues({});
      final adapter = _RejectingAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final directory = await Directory.systemTemp.createTemp(
        'mediboy-rx-local-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}doctor-rx.jpg',
      );
      await file.writeAsBytes(const [1, 2, 3]);

      final first = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(false),
          dioProvider.overrideWithValue(dio),
          tokenStoreProvider.overrideWithValue(const NoTokenStore()),
          prescriptionStorageDirectoryProvider.overrideWithValue(
            Future.value(directory),
          ),
        ],
      );
      addTearDown(first.dispose);

      final uploaded = await first.read(prescriptionProvider.notifier).upload([
        file.path,
      ], select: true);

      expect(uploaded, isTrue);
      expect(
        first.read(prescriptionProvider).items.single.fileName,
        'doctor-rx.jpg',
      );
      expect(first.read(prescriptionProvider).selectionCount, 1);
      expect(adapter.requestCount, 0);
      final storedPath = first.read(prescriptionProvider).items.single.fileUrl!;
      expect(storedPath, isNot(startsWith('http')));
      expect(await File(storedPath).exists(), isTrue);
      await file.delete();

      final second = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(false),
          dioProvider.overrideWithValue(dio),
          tokenStoreProvider.overrideWithValue(const NoTokenStore()),
          prescriptionStorageDirectoryProvider.overrideWithValue(
            Future.value(directory),
          ),
        ],
      );
      addTearDown(second.dispose);
      await second.read(prescriptionProvider.notifier).load();

      expect(
        second.read(prescriptionProvider).items.single.fileName,
        'doctor-rx.jpg',
      );
      expect(
        second.read(prescriptionProvider).items.single.fileUrl,
        storedPath,
      );
      expect(await File(storedPath).exists(), isTrue);
      expect(adapter.requestCount, 0);

      final deleted = await second
          .read(prescriptionProvider.notifier)
          .delete(second.read(prescriptionProvider).items.single.id);
      expect(deleted, isTrue);
      expect(await File(storedPath).exists(), isFalse);

      final third = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(false),
          dioProvider.overrideWithValue(dio),
          tokenStoreProvider.overrideWithValue(const NoTokenStore()),
          prescriptionStorageDirectoryProvider.overrideWithValue(
            Future.value(directory),
          ),
        ],
      );
      addTearDown(third.dispose);
      await third.read(prescriptionProvider.notifier).load();
      expect(third.read(prescriptionProvider).items, isEmpty);
      expect(adapter.requestCount, 0);
    },
  );

  test(
    'switching accounts clears prescription state and isolates storage',
    () async {
      SharedPreferences.setMockInitialValues({});
      final directory = await Directory.systemTemp.createTemp(
        'mediboy-rx-accounts-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}${Platform.pathSeparator}rx.png');
      await file.writeAsBytes(const [1, 2, 3]);
      late _FixedAuthNotifier auth;
      final container = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(false),
          authStateProvider.overrideWith((ref) {
            auth = _FixedAuthNotifier(ref, _user('user-1'));
            return auth;
          }),
          prescriptionStorageDirectoryProvider.overrideWithValue(
            Future.value(directory),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(prescriptionProvider.notifier).upload([file.path]),
        isTrue,
      );
      expect(container.read(prescriptionProvider).items, hasLength(1));

      auth.switchTo(_user('user-2'));
      expect(container.read(prescriptionProvider).items, isEmpty);
      expect(
        await container.read(prescriptionProvider.notifier).upload([file.path]),
        isTrue,
      );

      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString('saved_prescriptions.user-1'), isNotNull);
      expect(preferences.getString('saved_prescriptions.user-2'), isNotNull);
    },
  );

  test('account switch discards an in-flight upload completion', () async {
    SharedPreferences.setMockInitialValues({});
    final directory = await Directory.systemTemp.createTemp('mediboy-rx-race-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}rx.png');
    await file.writeAsBytes(const [1, 2, 3]);
    final storageReady = Completer<Directory>();
    late _FixedAuthNotifier auth;
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(false),
        authStateProvider.overrideWith((ref) {
          auth = _FixedAuthNotifier(ref, _user('user-1'));
          return auth;
        }),
        prescriptionStorageDirectoryProvider.overrideWithValue(
          storageReady.future,
        ),
      ],
    );
    addTearDown(container.dispose);

    final pendingUpload = container.read(prescriptionProvider.notifier).upload([
      file.path,
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    auth.switchTo(_user('user-2'));
    storageReady.complete(directory);

    expect(await pendingUpload, isFalse);
    expect(container.read(prescriptionProvider).items, isEmpty);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('saved_prescriptions.user-2'), isNull);
  });

  test('legacy unscoped prescriptions migrate to the signed-in user', () async {
    SharedPreferences.setMockInitialValues({
      'saved_prescriptions': jsonEncode([
        {
          'id': 'legacy-rx',
          'file_name': 'old-prescription.jpg',
          'file_url': 'old-prescription.jpg',
        },
      ]),
    });
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(false),
        authStateProvider.overrideWith(
          (ref) => _FixedAuthNotifier(ref, _user('user-1')),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(prescriptionProvider.notifier).load();

    final record = container.read(prescriptionProvider).items.single;
    expect(record.id, 'legacy-rx');
    expect(record.fileName, 'old-prescription.jpg');
    expect(record.fileUrl, 'old-prescription.jpg');
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('saved_prescriptions.user-1'), isNotNull);
    expect(preferences.getString('saved_prescriptions'), isNull);
  });
}

UserModel _user(String id) => UserModel(
  id: id,
  firstName: 'Test',
  lastName: 'User',
  phone: '01600000000',
);

class _FixedAuthNotifier extends AuthNotifier {
  _FixedAuthNotifier(super.ref, UserModel user) {
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  @override
  Future<void> checkAuthStatus() async {}

  void switchTo(UserModel user) {
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }
}

class _RejectingAdapter implements HttpClientAdapter {
  int requestCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    throw StateError('Prescription storage must not call the API.');
  }
}
