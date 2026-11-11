import '../domain/models/user_model.dart';
import '../domain/repositories/auth_repository.dart';

class MockAuthRepositoryImpl implements AuthRepository {
  // The app always starts as a guest. A demo user is created after login.
  UserModel? _currentUser;

  @override
  Future<UserModel?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _currentUser;
  }

  @override
  Future<UserModel> login(String phone, String password) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (phone.trim().isEmpty || password.trim().isEmpty) {
      throw ArgumentError('Phone number and password are required.');
    }
    _currentUser = UserModel(
      id: 'usr_1001',
      firstName: 'Fazle',
      lastName: 'Rabbi',
      phone: phone,
      walletBalance: 120.00,
      bloodGroup: 'O+',
      willingToDonateBlood: true,
    );
    return _currentUser!;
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
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = UserModel(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      walletBalance: 0.00,
      bloodGroup: 'O+',
      willingToDonateBlood: true,
    );
    return _currentUser!;
  }

  @override
  Future<void> sendRegistrationOtp(String phone) async {
    if (phone.trim().isEmpty) throw ArgumentError('Phone number is required.');
  }

  @override
  Future<void> sendPasswordResetOtp(String phone) async {
    if (phone.trim().isEmpty) throw ArgumentError('Phone number is required.');
  }

  @override
  Future<void> verifyPasswordResetOtp(String phone, String otp) async {
    if (phone.trim().isEmpty || otp.trim().isEmpty) {
      throw ArgumentError('Phone number and OTP are required.');
    }
  }

  @override
  Future<void> resetPassword(String phone, String password, String otp) async {
    if (phone.trim().isEmpty || password.isEmpty || otp.trim().isEmpty) {
      throw ArgumentError('Phone number, OTP, and password are required.');
    }
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _currentUser = null;
  }

  @override
  Future<UserModel> updateProfile(UserModel updatedUser) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _currentUser = updatedUser;
    return _currentUser!;
  }
}
