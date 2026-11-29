import '../../models/auth_response_model.dart';
import '../../models/user_model.dart';

/// Kontrak abstrak autentikasi & profil (siap untuk Laravel Sanctum).
abstract interface class AuthRepository {
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  });

  Future<AuthResponseModel> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  });

  Future<void> sendForgotPasswordEmail({required String email});

  Future<UserModel?> getCurrentUser();

  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  });

  Future<void> logout();
}

