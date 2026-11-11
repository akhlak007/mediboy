import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/network/token_store.dart';
import '../domain/models/user_model.dart';
import '../domain/repositories/auth_repository.dart';
import 'account_api_service.dart';

class ApiAuthRepositoryImpl implements AuthRepository {
  final AccountApiService _api;
  final TokenStore _tokenStore;

  const ApiAuthRepositoryImpl({
    required AccountApiService api,
    required TokenStore tokenStore,
  }) : _api = api,
       _tokenStore = tokenStore;

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) return null;
    var user = _userFromResponse(await _api.userDetails());
    try {
      user = user.copyWith(walletBalance: await _api.walletBalance());
    } catch (_) {
      // A wallet failure must not discard a valid persisted session.
    }
    return user;
  }

  @override
  Future<UserModel> login(String phone, String password) async {
    try {
      final response = await _api.login(phone, password);
      var user = _userFromResponse(response);
      if (user.id.isEmpty) user = _userFromResponse(await _api.userDetails());
      if (user.id.isEmpty) {
        throw const ApiException('The authenticated user profile is missing.');
      }
      try {
        user = user.copyWith(walletBalance: await _api.walletBalance());
      } catch (_) {
        // Wallet availability must not invalidate an otherwise valid login.
      }
      return user;
    } catch (_) {
      await _tokenStore.clear();
      rethrow;
    }
  }

  @override
  Future<UserModel> register(
    String firstName,
    String lastName,
    String phone,
    String password,
    String otp, {
    String? referralId,
  }) async {
    try {
      final response = await _api.register(
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        password: password,
        otp: otp,
        referenceBy: referralId,
      );
      final savedToken = await _tokenStore.read();
      if (savedToken == null || savedToken.isEmpty) {
        try {
          await _api.login(phone, password);
        } catch (_) {
          // Proceed with registration response when register endpoint omits token.
        }
      }
      var user = _userFromResponse(response);
      if (user.id.isEmpty) {
        user = _userFromResponse(await _api.userDetails());
      } else if (user.phone.isEmpty) {
        try {
          final detailed = _userFromResponse(await _api.userDetails());
          if (detailed.id.isNotEmpty) user = detailed;
        } catch (_) {
          // Registration already succeeded; submitted data can fill omissions.
        }
      }
      if (user.id.isEmpty) {
        throw const ApiException('The registered user profile is missing.');
      }
      if (user.phone.isEmpty) user = user.copyWith(phone: phone);
      return user;
    } catch (_) {
      await _tokenStore.clear();
      rethrow;
    }
  }

  @override
  Future<void> sendRegistrationOtp(String phone) =>
      _api.sendRegistrationOtp(phone);

  @override
  Future<void> sendPasswordResetOtp(String phone) =>
      _api.sendPasswordResetOtp(phone);

  @override
  Future<void> verifyPasswordResetOtp(String phone, String otp) async {
    await _api.verifyPasswordResetOtp(phone, otp);
  }

  @override
  Future<void> resetPassword(String phone, String password, String otp) =>
      _api.resetPassword(phone: phone, password: password, otp: otp);

  @override
  Future<void> logout() => _api.logout();

  @override
  Future<UserModel> updateProfile(UserModel updatedUser) async {
    final response = await _api.updateProfile(
      firstName: updatedUser.firstName,
      lastName: updatedUser.lastName,
      bloodGroup: updatedUser.bloodGroup,
      donateBlood: updatedUser.willingToDonateBlood,
    );
    final parsed = _userFromResponse(response);
    return parsed.id.isEmpty ? updatedUser : parsed;
  }

  UserModel _userFromResponse(Map<String, dynamic> response) {
    Object? raw = response['user'] ?? response['data'] ?? response;
    if (raw is Map && raw['user'] is Map) raw = raw['user'];
    final json = asJsonMap(raw, context: 'user');
    return UserModel(
      id: stringValue(json['id']),
      firstName: stringValue(json['firstName'] ?? json['first_name']),
      lastName: stringValue(json['lastName'] ?? json['last_name']),
      phone: stringValue(
        json['phoneNumber'] ?? json['phone_number'] ?? json['phone'],
      ),
      walletBalance: doubleValue(
        json['walletBalance'] ?? json['wallet_balance'] ?? json['balance'],
      ),
      bloodGroup: (json['bloodGroup'] ?? json['blood_group'])?.toString(),
      willingToDonateBlood: boolValue(
        json['donateBlood'] ?? json['donate_blood'],
      ),
      email: json['email']?.toString(),
      referenceCode: (json['referenceCode'] ?? json['reference_code'])
          ?.toString(),
    );
  }
}
