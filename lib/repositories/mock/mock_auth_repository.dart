import '../../core/errors/app_exception.dart';
import '../../core/network/token_storage.dart';
import '../../models/auth_response_model.dart';
import '../../models/user_model.dart';
import '../contracts/auth_repository.dart';
import 'mock_seed_data.dart';

class MockAuthRepository implements AuthRepository {
  final MockSeedData _store;
  final TokenStorage _tokenStorage;
  final Duration delay;

  MockAuthRepository(
    this._store,
    this._tokenStorage, {
    this.delay = const Duration(milliseconds: 500),
  });

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    await Future.delayed(delay);

    final normalizedEmail = email.trim().toLowerCase();
    final errors = <String, List<String>>{};
    if (normalizedEmail.isEmpty) {
      errors['email'] = ['Email wajib diisi.'];
    }
    if (password.isEmpty) {
      errors['password'] = ['Password wajib diisi.'];
    }
    if (errors.isNotEmpty) {
      throw ValidationException('Validasi login gagal.', errors: errors);
    }

    UserModel? matched;
    for (final user in _store.users) {
      if (user.email.toLowerCase() == normalizedEmail) {
        matched = user;
        break;
      }
    }

    if (matched == null || _store.passwords[matched.id] != password) {
      throw const ValidationException(
        'Email atau password salah.',
        errors: {
          'email': ['Kredensial tidak cocok dengan data terdaftar.'],
        },
      );
    }

    _store.currentUserId = matched.id;
    final token =
        'sanctum_mock_${matched.id}_${DateTime.now().millisecondsSinceEpoch}';
    await _tokenStorage.saveToken(token);

    return AuthResponseModel(token: token, user: matched);
  }

  @override
  Future<AuthResponseModel> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    await Future.delayed(delay);

    final trimmedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final errors = <String, List<String>>{};

    if (trimmedName.isEmpty) {
      errors['full_name'] = ['Nama lengkap wajib diisi.'];
    }
    if (normalizedEmail.isEmpty) {
      errors['email'] = ['Email wajib diisi.'];
    } else if (_store.users.any(
      (u) => u.email.toLowerCase() == normalizedEmail,
    )) {
      errors['email'] = ['Email sudah terdaftar di sistem.'];
    }
    if (password.length < 6) {
      errors['password'] = ['Password minimal 6 karakter.'];
    }
    if (password != passwordConfirmation) {
      errors['password_confirmation'] = ['Konfirmasi password tidak cocok.'];
    }

    if (errors.isNotEmpty) {
      throw ValidationException('Registrasi tidak valid.', errors: errors);
    }

    final now = DateTime.now();
    final newUser = UserModel(
      id: 'user_${now.millisecondsSinceEpoch}',
      fullName: trimmedName,
      email: normalizedEmail,
      createdAt: now,
      updatedAt: now,
    );

    _store.users.add(newUser);
    _store.passwords[newUser.id] = password;
    _store.currentUserId = newUser.id;

    final token = 'sanctum_mock_${newUser.id}_${now.millisecondsSinceEpoch}';
    await _tokenStorage.saveToken(token);

    return AuthResponseModel(token: token, user: newUser);
  }

  @override
  Future<void> sendForgotPasswordEmail({required String email}) async {
    await Future.delayed(delay);

    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      throw const ValidationException(
        'Email wajib diisi.',
        errors: {
          'email': ['Alamat email wajib diisi.'],
        },
      );
    }

    final exists = _store.users.any(
      (u) => u.email.toLowerCase() == normalizedEmail,
    );
    if (!exists) {
      throw const ValidationException(
        'Email tidak ditemukan.',
        errors: {
          'email': ['Email tidak terdaftar pada akun KelompokIn.'],
        },
      );
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 150));
    final token = await _tokenStorage.getToken();
    if (token == null || _store.currentUserId == null) {
      return null;
    }
    return _store.currentUser;
  }

  @override
  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
  }) async {
    await Future.delayed(delay);

    final current = _store.currentUser;
    if (current == null) throw const UnauthorizedException();

    final trimmedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final errors = <String, List<String>>{};

    if (trimmedName.isEmpty) {
      errors['full_name'] = ['Nama lengkap tidak boleh kosong.'];
    }
    if (normalizedEmail.isEmpty) {
      errors['email'] = ['Email tidak boleh kosong.'];
    } else if (_store.users.any(
      (u) => u.id != current.id && u.email.toLowerCase() == normalizedEmail,
    )) {
      errors['email'] = ['Email sudah digunakan oleh pengguna lain.'];
    }
    if (errors.isNotEmpty) {
      throw ValidationException('Pembaruan profil gagal.', errors: errors);
    }

    final updated = current.copyWith(
      fullName: trimmedName,
      email: normalizedEmail,
      updatedAt: DateTime.now(),
    );

    final idx = _store.users.indexWhere((u) => u.id == current.id);
    if (idx != -1) {
      _store.users[idx] = updated;
    }
    return updated;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    await Future.delayed(delay);

    final current = _store.currentUser;
    if (current == null) throw const UnauthorizedException();

    final errors = <String, List<String>>{};
    if (_store.passwords[current.id] != currentPassword) {
      errors['current_password'] = ['Password saat ini tidak sesuai.'];
    }
    if (newPassword.length < 6) {
      errors['new_password'] = ['Password baru minimal 6 karakter.'];
    }
    if (newPassword != newPasswordConfirmation) {
      errors['new_password_confirmation'] = [
        'Konfirmasi password baru tidak cocok.',
      ];
    }

    if (errors.isNotEmpty) {
      throw ValidationException('Gagal mengubah password.', errors: errors);
    }

    _store.passwords[current.id] = newPassword;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 250));
    _store.currentUserId = null;
    await _tokenStorage.clearToken();
  }
}

