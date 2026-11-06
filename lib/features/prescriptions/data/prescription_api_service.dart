import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';

class PrescriptionApiService {
  static const int maxFileBytes = 2 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'pdf'};

  final ApiClient _client;

  const PrescriptionApiService(this._client);

  Future<List<Map<String, dynamic>>> prescriptions() async {
    final response = await _client.get('/prescription');
    Object? raw = unwrapData(response.data);
    if (raw is Map) {
      raw = raw['prescriptions'] ??
          raw['items'] ??
          raw['data'] ??
          raw['rows'] ??
          raw['list'];
    }
    return asJsonList(
      raw,
      context: 'prescriptions',
    ).map((item) => asJsonMap(item, context: 'prescription')).toList();
  }

  Future<Map<String, dynamic>> upload(List<String> filePaths) async {
    final form = await _formData(filePaths);
    final response = await _client.post('/prescription', data: form);
    return asJsonMap(response.data, context: 'prescription upload');
  }

  Future<Map<String, dynamic>> uploadAndSelect(List<String> filePaths) async {
    final form = await _formData(filePaths);
    try {
      final response = await _client.post(
        '/uploadselectprescription',
        data: form,
      );
      return asJsonMap(response.data, context: 'prescription upload and select');
    } catch (_) {
      return upload(filePaths);
    }
  }

  Future<void> deletePrescription(String id) async {
    await _client.delete('/deleteprescription/$id');
  }

  Future<FormData> _formData(List<String> filePaths) async {
    if (filePaths.isEmpty) {
      throw const ApiException('Select at least one prescription file.');
    }
    final fields = <String, dynamic>{};
    for (var index = 0; index < filePaths.length; index++) {
      final path = filePaths[index];
      final file = File(path);
      if (!await file.exists()) {
        throw ApiException('Prescription file not found: ${_fileName(path)}');
      }
      final extension = _fileName(path).split('.').last.toLowerCase();
      if (!allowedExtensions.contains(extension)) {
        throw const ApiException(
          'Prescription files must be JPG, JPEG, PNG, or PDF.',
        );
      }
      if (await file.length() > maxFileBytes) {
        throw ApiException('${_fileName(path)} is larger than 2 MB.');
      }
      fields['Files[$index]'] = await MultipartFile.fromFile(
        path,
        filename: _fileName(path),
      );
    }
    return FormData.fromMap(fields);
  }

  String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;
}
