import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';

class PrescriptionApiService {
  static const int maxFileBytes = 10 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png'};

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
    try {
      final response = await _client.post('/prescription', data: form);
      return asJsonMap(response.data, context: 'prescription upload');
    } on ApiException catch (e) {
      debugPrint(
        '[PrescriptionApiService] /prescription failed (${e.statusCode}): ${e.message}, validation: ${e.validationErrors}, payload: ${e.payload}',
      );
      rethrow;
    } catch (e) {
      debugPrint('[PrescriptionApiService] upload unexpected error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> uploadAndSelect(List<String> filePaths) async {
    final form = await _checkoutFormData(filePaths);
    try {
      final response = await _client.post(
        '/uploadselectprescription',
        data: form,
      );
      return asJsonMap(
        response.data,
        context: 'prescription upload and select',
      );
    } on ApiException catch (e) {
      debugPrint(
        '[PrescriptionApiService] /uploadselectprescription failed (${e.statusCode}): ${e.message}, validation: ${e.validationErrors}, payload: ${e.payload}',
      );
      if (e.statusCode == 404 || e.statusCode == 405) {
        debugPrint(
          '[PrescriptionApiService] /uploadselectprescription not found (${e.statusCode}), falling back to /prescription',
        );
        return upload(filePaths);
      }
      rethrow;
    } catch (e) {
      debugPrint('[PrescriptionApiService] uploadAndSelect unexpected error: $e');
      rethrow;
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
          'Prescription files must be JPG, JPEG, or PNG.',
        );
      }
      if (await file.length() > maxFileBytes) {
        throw ApiException('${_fileName(path)} is larger than 10 MB.');
      }
      final mimeType = extension == 'png'
          ? MediaType('image', 'png')
          : MediaType('image', 'jpeg');
      fields['Files[$index]'] = await MultipartFile.fromFile(
        path,
        filename: _fileName(path),
        contentType: mimeType,
      );
    }
    return FormData.fromMap(fields);
  }

  Future<FormData> _checkoutFormData(List<String> filePaths) async {
    if (filePaths.isEmpty) {
      throw const ApiException('Select at least one prescription file.');
    }
    for (final path in filePaths) {
      final file = File(path);
      if (!await file.exists()) {
        throw ApiException('Prescription file not found: ${_fileName(path)}');
      }
      final extension = _fileName(path).split('.').last.toLowerCase();
      if (!allowedExtensions.contains(extension)) {
        throw const ApiException(
          'Prescription files must be JPG, JPEG, or PNG.',
        );
      }
      if (await file.length() > maxFileBytes) {
        throw ApiException('${_fileName(path)} is larger than 10 MB.');
      }
    }

    final firstPath = filePaths.first;
    final firstFileName = _fileName(firstPath);
    final firstExt = firstFileName.split('.').last.toLowerCase();
    final firstMime = firstExt == 'png'
        ? MediaType('image', 'png')
        : MediaType('image', 'jpeg');

    final fields = <String, dynamic>{
      'file': await MultipartFile.fromFile(
        firstPath,
        filename: firstFileName,
        contentType: firstMime,
      ),
      'prescription': await MultipartFile.fromFile(
        firstPath,
        filename: firstFileName,
        contentType: firstMime,
      ),
    };

    for (var index = 0; index < filePaths.length; index++) {
      final ext = _fileName(filePaths[index]).split('.').last.toLowerCase();
      final mime = ext == 'png'
          ? MediaType('image', 'png')
          : MediaType('image', 'jpeg');
      fields['Files[$index]'] = await MultipartFile.fromFile(
        filePaths[index],
        filename: _fileName(filePaths[index]),
        contentType: mime,
      );
      fields['files[$index]'] = await MultipartFile.fromFile(
        filePaths[index],
        filename: _fileName(filePaths[index]),
        contentType: mime,
      );
    }

    return FormData.fromMap(fields);
  }

  String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;
}
