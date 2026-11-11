import '../models/user_model.dart';

abstract class AuthRepository {
  Future<UserModel?> getCurrentUser();
  Future<UserModel> login(String phone, String password);
  Future<UserModel> register(
    String firstName,
    String lastName,
    String phone,
    String password,
    String otp, {
    String? referralId,
  });
  Future<void> sendRegistrationOtp(String phone);
  Future<void> sendPasswordResetOtp(String phone);
  Future<void> verifyPasswordResetOtp(String phone, String otp);
  Future<void> resetPassword(String phone, String password, String otp);
  Future<void> logout();
  Future<UserModel> updateProfile(UserModel updatedUser);
}
