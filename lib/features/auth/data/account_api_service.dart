import 'dart:convert';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';

class AccountApiService {
  final ApiClient _client;

  const AccountApiService(this._client);

  Future<Map<String, dynamic>> login(String phone, String password) async {
    final response = await _client.post(
      '/login',
      data: {'phoneNumber': phone, 'password': password},
    );
    final body = asJsonMap(response.data, context: 'login');
    final token = _findToken(body);
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Login succeeded without an authentication token.',
      );
    }
    await _client.tokenStore.write(token);
    return body;
  }

  Future<Map<String, dynamic>> userDetails() async {
    final response = await _client.get('/userdetails');
    return asJsonMap(response.data, context: 'user details');
  }

  Future<void> sendRegistrationOtp(String phone) async {
    await _client.post('/user/guest_user_send_otp', data: {'number': phone});
  }

  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String otp,
    Object? referenceBy = 1,
  }) async {
    final resolvedRefBy = switch (referenceBy) {
      final String s when s.trim().isEmpty => 1,
      final String s => int.tryParse(s.trim()) ?? s.trim(),
      null => 1,
      _ => referenceBy,
    };
    final response = await _client.post(
      '/register',
      data: {
        'firstName': firstName,
        'lastName': lastName,
        'phoneNumber': phone,
        'password': password,
        'termsConditions': 1,
        'ref_by': resolvedRefBy,
        'otp': otp,
      },
    );
    final body = asJsonMap(response.data, context: 'registration');
    final token = _findToken(body);
    if (token != null && token.isNotEmpty) {
      await _client.tokenStore.write(token);
    }
    return body;
  }

  Future<void> sendPasswordResetOtp(String phone) async {
    await _client.post('/user/send_otp', data: {'number': phone});
  }

  Future<Map<String, dynamic>> verifyPasswordResetOtp(
    String phone,
    String otp,
  ) async {
    final response = await _client.post(
      '/user/verify_otp',
      data: {'number': phone, 'otp': otp},
    );
    return asJsonMap(response.data, context: 'OTP verification');
  }

  Future<void> resetPassword({
    required String phone,
    required String password,
    required String otp,
  }) async {
    await _client.post(
      '/user/password_reset',
      data: {'phoneNumber': phone, 'password': password, 'otp': otp},
    );
  }

  Future<Map<String, dynamic>> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _client.post(
      '/update_password',
      data: {
        // Backend field spelling follows the supplied API collection.
        'current_passowrd': currentPassword,
        'new_passowrd': newPassword,
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
    dynamic raw = response.data;
    if (raw is String) {
      try {
        raw = jsonDecode(raw);
      } catch (_) {}
    }
    if (raw is Map) {
      final data = asJsonMap(raw, context: 'update password');
      final success = data['success'];
      final status = data['status'];
      final code = data['code'];
      final msg = ApiClient.extractMessage(data) ??
          data['message']?.toString() ??
          data['error']?.toString();

      final isExplicitFailure = success == false ||
          success == 0 ||
          success == '0' ||
          success == 'false' ||
          status == false ||
          status == 0 ||
          status == '0' ||
          status == 'false' ||
          status == 400 ||
          status == '400' ||
          status == 401 ||
          status == '401' ||
          status == 422 ||
          status == '422' ||
          code == 400 ||
          code == '400' ||
          code == 401 ||
          code == '401' ||
          code == 422 ||
          code == '422' ||
          status?.toString().toLowerCase() == 'error' ||
          status?.toString().toLowerCase() == 'failed' ||
          status?.toString().toLowerCase() == 'fail' ||
          (data['error'] != null &&
              data['error'] != false &&
              data['error'] != 0 &&
              data['error'] != '') ||
          (data['errors'] != null &&
              data['errors'] is Map &&
              (data['errors'] as Map).isNotEmpty) ||
          (data['errors'] != null &&
              data['errors'] is List &&
              (data['errors'] as List).isNotEmpty);

      final lowerMsg = msg?.toLowerCase() ?? '';
      final indicatesFailure = lowerMsg.contains('wrong') ||
          lowerMsg.contains('not match') ||
          lowerMsg.contains("doesn't match") ||
          lowerMsg.contains("don't match") ||
          lowerMsg.contains('does not match') ||
          lowerMsg.contains('did not match') ||
          lowerMsg.contains('not matched') ||
          lowerMsg.contains('incorrect') ||
          lowerMsg.contains('not correct') ||
          lowerMsg.contains('invalid') ||
          lowerMsg.contains('not valid') ||
          lowerMsg.contains('failed') ||
          lowerMsg.contains('failure') ||
          lowerMsg.contains('mismatch') ||
          lowerMsg.contains('error') ||
          lowerMsg.contains('unauthorized') ||
          (lowerMsg.contains('current password') &&
              !lowerMsg.contains('success'));

      final hasExplicitSuccessFlag = success == true ||
          success == 1 ||
          success == '1' ||
          success == 'true' ||
          status == true ||
          status == 1 ||
          status == '1' ||
          status == 'true' ||
          status?.toString().toLowerCase() == 'success' ||
          status?.toString().toLowerCase() == 'ok';

      final hasSuccessMessage = (lowerMsg.contains('success') ||
              lowerMsg.contains('updated') ||
              lowerMsg.contains('changed')) &&
          !indicatesFailure;

      final isSuccess = (hasExplicitSuccessFlag || hasSuccessMessage) &&
          !isExplicitFailure &&
          !indicatesFailure;

      if (!isSuccess) {
        throw ApiException(
          msg ?? 'Incorrect current password. Please try again.',
          statusCode: response.statusCode,
          payload: data,
        );
      }
      return data;
    } else if (raw is String && raw.trim().isNotEmpty) {
      final lower = raw.toLowerCase();
      if (!lower.contains('success')) {
        throw ApiException(raw.trim(), statusCode: response.statusCode);
      }
    }
    return const {};
  }

  Future<Map<String, dynamic>> updateProfile({
    required String firstName,
    required String lastName,
    String? bloodGroup,
    bool? donateBlood,
  }) async {
    final response = await _client.post(
      '/update_profile',
      data: {
        'firstName': firstName,
        'lastName': lastName,
        if (bloodGroup != null) 'bloodGroup': bloodGroup,
        if (donateBlood != null) 'donateBlood': donateBlood ? 1 : 0,
      },
    );
    return asJsonMap(response.data, context: 'profile update');
  }

  Future<double> walletBalance() async {
    final response = await _client.get('/user/current_wallet');
    final value = unwrapData(response.data);
    if (value is num || value is String) return _validWalletBalance(value);
    final map = asJsonMap(value, context: 'wallet');
    return _validWalletBalance(
      map['balance'] ?? map['wallet_balance'] ?? map['current_wallet'],
    );
  }

  double _validWalletBalance(Object? raw) {
    final value = double.tryParse(raw?.toString() ?? '');
    if (value == null || !value.isFinite || value < 0) {
      throw const ApiException(
        'The server returned an invalid wallet balance.',
      );
    }
    return value;
  }

  Future<void> saveGuestAddress(Map<String, dynamic> payload) async {
    await _client.post('/user/save_guest_user_active_address', data: payload);
  }

  Future<void> logout() async {
    try {
      await _client.post('/logout');
    } finally {
      await _client.tokenStore.clear();
    }
  }

  String? _findToken(Map<String, dynamic> body) {
    Object? value = body['token'] ?? body['access_token'];
    final data = body['data'];
    if (value == null && data is Map) {
      value = data['token'] ?? data['access_token'];
    }
    return value?.toString();
  }
}
