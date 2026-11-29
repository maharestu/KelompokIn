import 'package:shared_preferences/shared_preferences.dart';

/// Kontrak penyimpanan Bearer Token Laravel Sanctum.
abstract interface class TokenStorage {
  Future<String?> getToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
}

/// Implementasi penyimpanan token sementara di memori untuk mode Mock & Unit Test.
class InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> saveToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearToken() async {
    _token = null;
  }
}

/// Implementasi penyimpanan token persisten menggunakan SharedPreferences
/// (berjalan di Web, Android, iOS, dan Desktop).
class PersistentTokenStorage implements TokenStorage {
  static const String _tokenKey = 'kelompokin_sanctum_token';

  @override
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  @override
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  @override
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
