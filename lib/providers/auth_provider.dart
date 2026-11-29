import 'package:flutter/foundation.dart';
import '../core/errors/app_exception.dart';
import '../models/user_model.dart';
import '../repositories/contracts/auth_repository.dart';

/// Controller autentikasi & sesi pengguna (siap dihubungkan ke Laravel Sanctum).
class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  AuthProvider(this._authRepository);

  UserModel? _currentUser;
  bool _isInitialized = false;
  bool _hasSeenOnboarding = false;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isInitialized => _isInitialized;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;

  void clearErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      _errorMessage = null;
      _fieldErrors = const {};
      notifyListeners();
    }
  }

  void clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      final updated = Map<String, String>.from(_fieldErrors)..remove(field);
      _fieldErrors = updated;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await Future.delayed(const Duration(milliseconds: 900));
      _currentUser = await _authRepository.getCurrentUser();
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  void completeOnboarding() {
    if (!_hasSeenOnboarding) {
      _hasSeenOnboarding = true;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setSubmitting(true);
    try {
      final response = await _authRepository.login(
        email: email,
        password: password,
      );
      _currentUser = response.user;
      _hasSeenOnboarding = true;
      return true;
    } on ValidationException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    _setSubmitting(true);
    try {
      final response = await _authRepository.register(
        fullName: fullName,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      _currentUser = response.user;
      _hasSeenOnboarding = true;
      return true;
    } on ValidationException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> sendForgotPasswordEmail({required String email}) async {
    _setSubmitting(true);
    try {
      await _authRepository.sendForgotPasswordEmail(email: email);
      return true;
    } on ValidationException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String email,
  }) async {
    _setSubmitting(true);
    try {
      _currentUser = await _authRepository.updateProfile(
        fullName: fullName,
        email: email,
      );
      return true;
    } on ValidationException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    _setSubmitting(true);
    try {
      await _authRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        newPasswordConfirmation: newPasswordConfirmation,
      );
      return true;
    } on ValidationException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<void> logout() async {
    _setSubmitting(true);
    try {
      await _authRepository.logout();
      _currentUser = null;
    } finally {
      _setSubmitting(false);
    }
  }

  void _setSubmitting(bool loading) {
    _isLoading = loading;
    if (loading) {
      _errorMessage = null;
      _fieldErrors = const {};
    }
    notifyListeners();
  }
}

