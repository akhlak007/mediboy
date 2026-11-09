import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/json_utils.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final prescriptionStorageDirectoryProvider = Provider<Future<Directory>>(
  (ref) => getApplicationSupportDirectory(),
);

String prescriptionMediaUrl(Object? raw) {
  final value = raw?.toString().trim() ?? '';
  if (value.isEmpty || value.startsWith('assets/')) return value;
  final parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme) return value;

  final apiUri = Uri.parse(ApiConfig.baseUrl);
  final origin = Uri(
    scheme: apiUri.scheme,
    host: apiUri.host,
    port: apiUri.hasPort ? apiUri.port : null,
  );

  String path = value.startsWith('/') ? value.substring(1) : value;
  if (!path.startsWith('storage/') &&
      !path.startsWith('uploads/') &&
      !path.startsWith('prescriptions/')) {
    path = 'storage/prescriptions/$path';
  } else if (path.startsWith('prescriptions/')) {
    path = 'storage/$path';
  }
  return origin.resolve('/$path').toString();
}

class PrescriptionRecord {
  final String id;
  final String fileName;
  final String? fileUrl;
  final String? localPath;

  const PrescriptionRecord({
    required this.id,
    required this.fileName,
    this.fileUrl,
    this.localPath,
  });

  String? get displayImageUrl {
    if (localPath != null && localPath!.trim().isNotEmpty) {
      final file = File(localPath!.trim());
      if (file.existsSync()) return file.path;
    }
    return fileUrl;
  }

  factory PrescriptionRecord.fromJson(
    Map<String, dynamic> json, {
    String? localPath,
  }) {
    final rawMedia = _prescriptionMediaValue(json);
    final rawUrl = rawMedia?.toString().trim();
    final url = json['is_local'] == true
        ? rawUrl
        : (rawUrl == null || rawUrl.isEmpty
            ? null
            : prescriptionMediaUrl(rawUrl));
    final explicitName =
        json['file_name'] ??
        json['fileName'] ??
        json['original_name'] ??
        json['originalName'] ??
        json['name'];
    final name = explicitName?.toString().trim().isNotEmpty == true
        ? explicitName.toString().trim()
        : _prescriptionFileName(rawUrl);
    return PrescriptionRecord(
      id: stringValue(
        json['id'] ?? json['prescription_id'] ?? json['prescriptionId'],
      ),
      fileName: name == null || name.isEmpty ? 'Prescription' : name,
      fileUrl: url,
      localPath: localPath ?? (json['local_path'] as String?),
    );
  }

  String get selectionValue {
    final source = fileUrl;
    if (source == null || source.isEmpty) return id;
    return source.split(RegExp(r'[/\\]')).last;
  }
}

class PrescriptionState {
  final List<PrescriptionRecord> items;
  final Set<String> selectedIds;
  final Set<String> selectedUploadValues;
  final bool isLoading;
  final bool isBusy;
  final String? error;

  const PrescriptionState({
    this.items = const [],
    this.selectedIds = const {},
    this.selectedUploadValues = const {},
    this.isLoading = false,
    this.isBusy = false,
    this.error,
  });

  PrescriptionState copyWith({
    List<PrescriptionRecord>? items,
    Set<String>? selectedIds,
    Set<String>? selectedUploadValues,
    bool? isLoading,
    bool? isBusy,
    String? error,
    bool clearError = false,
  }) => PrescriptionState(
    items: items ?? this.items,
    selectedIds: selectedIds ?? this.selectedIds,
    selectedUploadValues: selectedUploadValues ?? this.selectedUploadValues,
    isLoading: isLoading ?? this.isLoading,
    isBusy: isBusy ?? this.isBusy,
    error: clearError ? null : (error ?? this.error),
  );

  List<String> get selectedValues => {
    ...items
        .where((item) => selectedIds.contains(item.id))
        .map((item) => item.selectionValue),
    ...selectedUploadValues,
  }.toList();

  int get selectionCount => selectedValues.length;
}

final prescriptionProvider =
    StateNotifierProvider<PrescriptionNotifier, PrescriptionState>(
      (ref) => PrescriptionNotifier(ref),
    );

class PrescriptionNotifier extends StateNotifier<PrescriptionState> {
  static const _storageKeyPrefix = 'saved_prescriptions';
  static const _maxFileBytes = 10 * 1024 * 1024;
  static const _allowedExtensions = {'jpg', 'jpeg', 'png'};
  final Ref _ref;
  String? _loadedOwnerId;

  PrescriptionNotifier(this._ref) : super(const PrescriptionState()) {
    if (!_ref.read(liveApiEnabledProvider)) {
      _ref.listen<AuthState>(authStateProvider, (previous, next) {
        if (_ownerId(previous?.user?.id) != _ownerId(next.user?.id)) {
          _loadedOwnerId = null;
          state = const PrescriptionState();
        }
      });
    }
  }

  Future<void> load() async {
    final operationOwnerId = _ensureLocalOwner();
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (_ref.read(liveApiEnabledProvider)) {
        final rows = await _ref
            .read(prescriptionApiServiceProvider)
            .prescriptions();
        final rawRecords = rows.map(PrescriptionRecord.fromJson).toList();
        final records = _mergeRecords(state.items, rawRecords);
        _replaceRecords(records, selectedValues: state.selectedValues.toSet());
        return;
      }
      final ownerId = operationOwnerId!;
      final preferences = await SharedPreferences.getInstance();
      var stored = preferences.getString(_storageKeyFor(ownerId));
      final legacyStored = ownerId == 'guest' || stored != null
          ? null
          : preferences.getString(_storageKeyPrefix);
      stored ??= legacyStored;
      final records = stored == null
          ? <PrescriptionRecord>[]
          : _decodeLocalRecords(stored);
      if (legacyStored != null) {
        if (!_isCurrentOwner(ownerId)) return;
        final encodedRecords = _encodeLocalRecords(records);
        final migrated = await _persist(records, ownerId);
        if (!_isCurrentOwner(ownerId)) {
          final scopedKey = _storageKeyFor(ownerId);
          if (migrated && preferences.getString(scopedKey) == encodedRecords) {
            await preferences.remove(scopedKey);
          }
          return;
        }
        if (migrated) await preferences.remove(_storageKeyPrefix);
      }
      if (!_isCurrentOwner(ownerId)) return;
      final selectedValues = _loadedOwnerId == ownerId
          ? state.selectedValues.toSet()
          : <String>{};
      _loadedOwnerId = ownerId;
      _replaceRecords(records, selectedValues: selectedValues);
    } catch (error) {
      if (operationOwnerId != null && !_isCurrentOwner(operationOwnerId)) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        error: 'Unable to load saved prescriptions. Please try again.',
      );
    }
  }

  Future<bool> upload(
    List<String> paths, {
    bool select = false,
    bool? isCheckout,
  }) async {
    final operationOwnerId = _ensureLocalOwner();
    state = state.copyWith(isBusy: true, clearError: true);
    final validPaths = paths.where((path) => path.trim().isNotEmpty).toList();
    if (validPaths.isEmpty) {
      state = state.copyWith(
        isBusy: false,
        error: 'Select at least one prescription file.',
      );
      return false;
    }

    try {
      if (_ref.read(liveApiEnabledProvider)) {
        final useCheckout = isCheckout ?? select;
        return await _uploadWithApi(
          validPaths,
          select: select,
          isCheckout: useCheckout,
        );
      }
      final ownerId = operationOwnerId!;
      for (final path in validPaths) {
        final file = File(path);
        final fileName = path.split(RegExp(r'[/\\]')).last;
        if (!await file.exists()) {
          throw _PrescriptionStorageException(
            'Prescription file not found: $fileName',
          );
        }
        final extension = fileName.split('.').last.toLowerCase();
        if (!_allowedExtensions.contains(extension)) {
          throw const _PrescriptionStorageException(
            'Prescription files must be JPG, JPEG, or PNG.',
          );
        }
        if (await file.length() > _maxFileBytes) {
          throw _PrescriptionStorageException('$fileName is larger than 10 MB.');
        }
      }

      final uploaded = <PrescriptionRecord>[];
      final storageRoot = await _ref.read(prescriptionStorageDirectoryProvider);
      final directory = Directory(
        '${storageRoot.path}${Platform.pathSeparator}prescriptions'
        '${Platform.pathSeparator}$ownerId',
      );
      await directory.create(recursive: true);
      for (var index = 0; index < validPaths.length; index++) {
        final path = validPaths[index];
        final file = File(path);
        final fileName = path.split(RegExp(r'[/\\]')).last;
        final id = 'local-${DateTime.now().microsecondsSinceEpoch}-$index';
        final storedFile = await file.copy(
          '${directory.path}${Platform.pathSeparator}$id-$fileName',
        );
        uploaded.add(
          PrescriptionRecord(
            id: id,
            fileName: fileName,
            fileUrl: storedFile.path,
          ),
        );
      }

      if (!_isCurrentOwner(ownerId)) {
        await _deleteLocalCopies(uploaded);
        return false;
      }
      final records = _mergeRecords(state.items, uploaded);
      if (!await _persist(records, ownerId)) {
        await _deleteLocalCopies(uploaded);
        throw const _PrescriptionStorageException(
          'Unable to save the prescription. Please try again.',
        );
      }
      if (!_isCurrentOwner(ownerId)) return false;
      _loadedOwnerId = ownerId;
      final uploadedValues = uploaded
          .map((item) => item.selectionValue)
          .toSet();
      final selectedValues = {
        ...state.selectedValues.where((value) => value.isNotEmpty),
        if (select) ...uploadedValues,
      };
      _replaceRecords(records, selectedValues: selectedValues, isBusy: false);
      return true;
    } catch (error) {
      if (operationOwnerId != null && !_isCurrentOwner(operationOwnerId)) {
        return false;
      }
      state = state.copyWith(
        isBusy: false,
        error: error is _PrescriptionStorageException
            ? error.message
            : 'Unable to save the prescription. Please try again.',
      );
      return false;
    }
  }

  Future<bool> delete(String id) async {
    final operationOwnerId = _ensureLocalOwner();
    state = state.copyWith(isBusy: true, clearError: true);
    final originalItems = state.items;
    final originalSelection = state.selectedIds;
    final localPath = operationOwnerId == null
        ? null
        : _recordById(id)?.fileUrl;
    try {
      if (_ref.read(liveApiEnabledProvider)) {
        await _ref.read(prescriptionApiServiceProvider).deletePrescription(id);
      }
      final items = originalItems.where((item) => item.id != id).toList();
      if (operationOwnerId != null) {
        if (!await _persist(items, operationOwnerId)) {
          throw const _PrescriptionStorageException(
            'Unable to delete the prescription. Please try again.',
          );
        }
        if (!_isCurrentOwner(operationOwnerId)) return false;
        if (localPath != null && localPath.isNotEmpty) {
          final file = File(localPath);
          if (await file.exists()) await file.delete();
        }
      }
      final remainingSelection = {...originalSelection}..remove(id);
      state = state.copyWith(
        items: _sortPrescriptionsDesc(items),
        selectedIds: remainingSelection,
        isBusy: false,
        clearError: true,
      );
      return true;
    } catch (error) {
      if (operationOwnerId != null && !_isCurrentOwner(operationOwnerId)) {
        return false;
      }
      state = state.copyWith(
        isBusy: false,
        error: 'Unable to delete the prescription. Please try again.',
      );
      return false;
    }
  }

  void clearSelection() {
    _ensureLocalOwner();
    state = state.copyWith(
      selectedIds: const {},
      selectedUploadValues: const {},
    );
  }

  void deselect(String valueOrId) {
    _ensureLocalOwner();
    final selected = {...state.selectedIds};
    final uploaded = {...state.selectedUploadValues};

    final matchedItem = state.items.cast<PrescriptionRecord?>().firstWhere(
      (item) => item?.id == valueOrId || item?.selectionValue == valueOrId,
      orElse: () => null,
    );

    final targetId = matchedItem?.id ?? valueOrId;
    final targetValue = matchedItem?.selectionValue ?? valueOrId;

    selected.remove(targetId);
    selected.remove(targetValue);
    uploaded.remove(targetValue);
    uploaded.remove(targetId);

    state = state.copyWith(
      selectedIds: selected,
      selectedUploadValues: uploaded,
    );
  }

  void toggle(String id) {
    _ensureLocalOwner();
    final selected = {...state.selectedIds};
    final uploaded = {...state.selectedUploadValues};

    final matchedItem = state.items.cast<PrescriptionRecord?>().firstWhere(
      (item) => item?.id == id || item?.selectionValue == id,
      orElse: () => null,
    );

    final targetId = matchedItem?.id ?? id;
    final targetValue = matchedItem?.selectionValue ?? id;

    final isSelected = selected.contains(targetId) ||
        selected.contains(targetValue) ||
        uploaded.contains(targetValue) ||
        uploaded.contains(targetId);

    if (isSelected) {
      selected.remove(targetId);
      selected.remove(targetValue);
      uploaded.remove(targetValue);
      uploaded.remove(targetId);
    } else {
      selected.add(targetId);
      if (targetValue.isNotEmpty && targetValue != targetId) {
        uploaded.add(targetValue);
      }
    }
    state = state.copyWith(
      selectedIds: selected,
      selectedUploadValues: uploaded,
    );
  }

  Future<bool> _uploadWithApi(
    List<String> validPaths, {
    required bool select,
    bool isCheckout = false,
  }) async {
    try {
      final api = _ref.read(prescriptionApiServiceProvider);
      final existingIds = state.items.map((item) => item.id).toSet();
      final existingValues = state.items.map((item) => item.selectionValue).toSet();
      final localPath = validPaths.isNotEmpty ? validPaths.first : null;

      final response = isCheckout
          ? await api.uploadAndSelect(validPaths)
          : await api.upload(validPaths);
      final uploaded = _recordsFromResponse(response, localPath: localPath);
      final uploadedValues = uploaded
          .map((item) => item.selectionValue)
          .where((value) => value.isNotEmpty)
          .toSet();
      final requestedNames = validPaths
          .map((path) => path.split(RegExp(r'[/\\]')).last.toLowerCase())
          .toSet();
      var records = _mergeRecords(uploaded, state.items);
      try {
        final rows = await api.prescriptions();
        final refreshed = rows.map((json) {
          final rec = PrescriptionRecord.fromJson(json);
          final matchesLocal = localPath != null &&
              (uploadedValues.contains(rec.selectionValue) ||
                  requestedNames.contains(rec.fileName.trim().toLowerCase()) ||
                  (rec.fileUrl != null &&
                      requestedNames.any(
                        (name) => rec.fileUrl!.toLowerCase().contains(name),
                      )));
          return matchesLocal
              ? PrescriptionRecord(
                  id: rec.id,
                  fileName: rec.fileName,
                  fileUrl: rec.fileUrl,
                  localPath: localPath,
                )
              : rec;
        }).toList();
        if (select && uploadedValues.isEmpty) {
          // 1. Try matching by requested original filename
          uploadedValues.addAll(
            refreshed
                .where(
                  (item) => requestedNames.contains(
                    item.fileName.trim().toLowerCase(),
                  ),
                )
                .map((item) => item.selectionValue)
                .where((value) => value.isNotEmpty),
          );

          // 2. If filenames don't match (server renamed the files), pick the new records
          if (uploadedValues.isEmpty) {
            final newRecords = refreshed
                .where(
                  (item) =>
                      !existingIds.contains(item.id) &&
                      !existingValues.contains(item.selectionValue),
                )
                .toList();
            if (newRecords.isNotEmpty) {
              uploadedValues.addAll(
                newRecords
                    .map((item) => item.selectionValue)
                    .where((value) => value.isNotEmpty),
              );
            }
          }

          // 3. If still empty, fall back to the most recent record
          if (uploadedValues.isEmpty && refreshed.isNotEmpty) {
            uploadedValues.add(refreshed.first.selectionValue);
          }
        }
        records = _mergeRecords(records, refreshed);
      } catch (e) {
        debugPrint(
          '[PrescriptionNotifier] Post-upload prescription refresh failed: $e',
        );
      }

      if (select && uploadedValues.isEmpty && records.isNotEmpty) {
        uploadedValues.add(records.first.selectionValue);
      }

      final selectedValues = {
        ...state.selectedValues.where((value) => value.isNotEmpty),
        if (select) ...uploadedValues,
      };
      if (select && uploadedValues.isEmpty && records.isEmpty) {
        state = state.copyWith(
          items: records,
          isBusy: false,
          error: 'The prescription uploaded but could not be selected.',
        );
        return false;
      }
      _replaceRecords(records, selectedValues: selectedValues, isBusy: false);
      return true;
    } catch (error) {
      debugPrint('[PrescriptionNotifier] Prescription upload failed: $error');
      if (error is ApiException) {
        debugPrint(
          '[PrescriptionNotifier] ApiException status: ${error.statusCode}, validation: ${error.validationErrors}, payload: ${error.payload}',
        );
      }
      state = state.copyWith(isBusy: false, error: _apiMessage(error));
      return false;
    }
  }

  List<PrescriptionRecord> _recordsFromResponse(
    Map<String, dynamic> response, {
    String? localPath,
  }) {
    Object? raw = unwrapData(response);
    if (raw is Map) {
      raw = raw['prescriptions'] ?? raw['items'] ?? raw['prescription'] ?? raw;
    }
    final values = raw is List ? raw : [raw];
    return values
        .where((item) => item != null)
        .map((item) {
          if (item is Map) {
            final record = PrescriptionRecord.fromJson(
              asJsonMap(item),
              localPath: localPath,
            );
            return record.id.isEmpty &&
                    (record.fileUrl == null || record.fileUrl!.isEmpty)
                ? null
                : record;
          }
          final value = item.toString();
          if (value.trim().isEmpty) return null;
          return PrescriptionRecord(
            id: value,
            fileName: value.split(RegExp(r'[/\\]')).last,
            fileUrl: prescriptionMediaUrl(value),
            localPath: localPath,
          );
        })
        .whereType<PrescriptionRecord>()
        .toList();
  }

  List<PrescriptionRecord> _mergeRecords(
    List<PrescriptionRecord> current,
    List<PrescriptionRecord> incoming,
  ) {
    final records = <String, PrescriptionRecord>{};
    for (final item in [...current, ...incoming]) {
      final key = item.selectionValue.isNotEmpty ? item.selectionValue : item.id;
      final existing = records[key];
      if (existing != null) {
        records[key] = PrescriptionRecord(
          id: item.id.isNotEmpty ? item.id : existing.id,
          fileName: item.fileName != 'Prescription'
              ? item.fileName
              : existing.fileName,
          fileUrl: item.fileUrl ?? existing.fileUrl,
          localPath: existing.localPath ?? item.localPath,
        );
      } else {
        records[key] = item;
      }
    }
    return _sortPrescriptionsDesc(records.values);
  }

  void _replaceRecords(
    List<PrescriptionRecord> records, {
    required Set<String> selectedValues,
    bool isBusy = false,
  }) {
    final sortedRecords = _sortPrescriptionsDesc(records);
    final selectedIds = sortedRecords
        .where((item) => selectedValues.contains(item.selectionValue))
        .map((item) => item.id)
        .toSet();
    final matchedValues = sortedRecords
        .where((item) => selectedIds.contains(item.id))
        .map((item) => item.selectionValue)
        .toSet();
    state = PrescriptionState(
      items: sortedRecords,
      selectedIds: selectedIds,
      selectedUploadValues: selectedValues.difference(matchedValues),
      isBusy: isBusy,
    );
  }

  static int _comparePrescriptionRecordsDesc(
    PrescriptionRecord a,
    PrescriptionRecord b,
  ) {
    final aId = a.id.trim();
    final bId = b.id.trim();
    if (aId.isEmpty && bId.isEmpty) return 0;
    if (aId.isEmpty) return -1;
    if (bId.isEmpty) return 1;

    final aInt = int.tryParse(aId);
    final bInt = int.tryParse(bId);
    if (aInt != null && bInt != null) {
      return bInt.compareTo(aInt);
    }

    final aDigits = RegExp(r'\d+').firstMatch(aId)?.group(0);
    final bDigits = RegExp(r'\d+').firstMatch(bId)?.group(0);
    if (aDigits != null && bDigits != null && aDigits != bDigits) {
      final aNum = int.tryParse(aDigits);
      final bNum = int.tryParse(bDigits);
      if (aNum != null && bNum != null) {
        return bNum.compareTo(aNum);
      }
    }

    return bId.compareTo(aId);
  }

  static List<PrescriptionRecord> _sortPrescriptionsDesc(
    Iterable<PrescriptionRecord> records,
  ) {
    final list = records.toList();
    list.sort(_comparePrescriptionRecordsDesc);
    return list;
  }

  Future<bool> _persist(
    List<PrescriptionRecord> records,
    String ownerId,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.setString(
      _storageKeyFor(ownerId),
      _encodeLocalRecords(records),
    );
  }

  String _encodeLocalRecords(List<PrescriptionRecord> records) {
    return jsonEncode(
      records
          .map(
            (item) => {
              'id': item.id,
              'file_name': item.fileName,
              'file_url': item.fileUrl,
              'is_local': true,
            },
          )
          .toList(),
    );
  }

  List<PrescriptionRecord> _decodeLocalRecords(String stored) {
    return (jsonDecode(stored) as List<dynamic>).map((item) {
      final json = Map<String, dynamic>.from(item as Map);
      json['is_local'] = true;
      return PrescriptionRecord.fromJson(json);
    }).toList();
  }

  String _apiMessage(Object error) {
    if (error is ApiException) {
      if (error.validationErrors.isNotEmpty) {
        final messages = error.validationErrors.values
            .expand((list) => list)
            .where((msg) => msg.trim().isNotEmpty)
            .toList();
        if (messages.isNotEmpty) {
          return messages.join(' ');
        }
      }
      return error.message;
    }
    return 'Unable to update prescriptions. Please try again.';
  }

  PrescriptionRecord? _recordById(String id) {
    for (final item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _deleteLocalCopies(List<PrescriptionRecord> records) async {
    for (final record in records) {
      final path = record.fileUrl;
      if (path == null || path.isEmpty) continue;
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  String get _storageOwnerId {
    return _ownerId(_ref.read(authStateProvider).user?.id);
  }

  String _storageKeyFor(String ownerId) => '$_storageKeyPrefix.$ownerId';

  String _ownerId(String? userId) {
    final trimmed = userId?.trim();
    final value = trimmed == null || trimmed.isEmpty ? 'guest' : trimmed;
    return value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  String? _ensureLocalOwner() {
    if (_ref.read(liveApiEnabledProvider)) return null;
    final ownerId = _storageOwnerId;
    if (_loadedOwnerId != null && _loadedOwnerId != ownerId) {
      state = const PrescriptionState();
    }
    _loadedOwnerId = ownerId;
    return ownerId;
  }

  bool _isCurrentOwner(String ownerId) => _storageOwnerId == ownerId;
}

class _PrescriptionStorageException implements Exception {
  final String message;

  const _PrescriptionStorageException(this.message);
}

Object? _prescriptionMediaValue(Map<String, dynamic> json) {
  const keys = [
    'file_url',
    'fileUrl',
    'prescription_url',
    'prescriptionUrl',
    'prescription_image_url',
    'prescriptionImageUrl',
    'prescription_path',
    'prescriptionPath',
    'prescription_image_path',
    'prescriptionImagePath',
    'image_url',
    'imageUrl',
    'image_path',
    'imagePath',
    'path',
    'url',
    'file',
    'image',
    'prescription_file',
    'prescriptionFile',
    'prescription_image',
    'prescriptionImage',
    'prescription',
    'media',
    'attachment',
    'files',
    'filename',
    'fileName',
    'file_name',
    'prescription_name',
    'prescriptionName',
    'document',
  ];
  for (final key in keys) {
    final value = _unwrapPrescriptionMedia(json[key]);
    if (value != null) return value;
  }
  return null;
}

Object? _unwrapPrescriptionMedia(Object? value) {
  if (value is String) return value.trim().isEmpty ? null : value.trim();
  if (value is List) {
    for (final item in value) {
      final media = _unwrapPrescriptionMedia(item);
      if (media != null) return media;
    }
  }
  if (value is Map) {
    return _prescriptionMediaValue(asJsonMap(value));
  }
  return null;
}

String? _prescriptionFileName(String? rawUrl) {
  final value = rawUrl?.trim() ?? '';
  if (value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  final path = uri?.path.isNotEmpty == true
      ? uri!.path
      : value.split('?').first;
  final segments = path.split(RegExp(r'[/\\]'));
  final name = segments.isEmpty ? '' : segments.last.trim();
  return name.isEmpty ? null : Uri.decodeComponent(name);
}
