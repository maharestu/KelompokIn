import '../../core/constants/api_endpoints.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/network/token_storage.dart';
import '../../models/auth_response_model.dart';
import '../../models/user_model.dart';
import '../contracts/auth_repository.dart';

/// Implementasi `AuthRepository` terhubung ke Laravel REST API + Sanctum.
class LaravelAuthRepository implements AuthRepository {
  final ApiClient _client;
  final TokenStorage _tokenStorage;

  LaravelAuthRepository(this._client, this._tokenStorage);

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.post(
      ApiEndpoints.login,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    final response = AuthResponseModel.fromJson(json);
    await _tokenStorage.saveToken(response.token);
    return response;
  }

  @override
  Future<AuthResponseModel> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _client.post(
      ApiEndpoints.register,
      body: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    final response = AuthResponseModel.fromJson(json);
    await _tokenStorage.saveToken(response.token);
    return response;
  }

  @override
  Future<void> sendForgotPasswordEmail({required String email}) async {
    await _client.post(
      ApiEndpoints.forgotPassword,
      body: {'email': email.trim()},
    );
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final json = await _client.get(ApiEndpoints.me);
      return UserModel.fromJson(json);
    } on UnauthorizedException {
      await _tokenStorage.clearToken();
      return null;
    }
  }

  @override
  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
  }) async {
    final json = await _client.put(
      ApiEndpoints.updateProfile,
      body: {
        'full_name': fullName.trim(),
        'email': email.trim(),
      },
    );
    return UserModel.fromJson(json);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    await _client.put(
      ApiEndpoints.changePassword,
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      },
    );
  }

  @override
  Future<void> logout() async {
    try {
      await _client.post(ApiEndpoints.logout);
    } catch (_) {
      // Tetap hapus token lokal meskipun token server sudah kadaluarsa.
    } finally {
      await _tokenStorage.clearToken();
    }
  }
}

