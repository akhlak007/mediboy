import '../models/user_model.dart';

abstract class AuthRepository {
  Future<UserModel?> getCurrentUser();
  Future<UserModel> login(String phone, String password);
  Future<UserModel> register(
    String firstName,
    String lastName,
    String phone,
    String password,
  );
  Future<void> logout();
  Future<UserModel> updateProfile(UserModel updatedUser);
}
