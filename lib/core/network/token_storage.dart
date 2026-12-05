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
/// dengan cache memori agar interceptor HTTP tidak membaca ulang disk tiap request.
class PersistentTokenStorage implements TokenStorage {
  static const String _tokenKey = 'kelompokin_sanctum_token';

  SharedPreferences? _prefs;
  String? _cachedToken;
  bool _hasLoaded = false;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<String?> getToken() async {
    if (_hasLoaded) return _cachedToken;
    final prefs = await _getPrefs();
    _cachedToken = prefs.getString(_tokenKey);
    _hasLoaded = true;
    return _cachedToken;
  }

  @override
  Future<void> saveToken(String token) async {
    _cachedToken = token;
    _hasLoaded = true;
    final prefs = await _getPrefs();
    await prefs.setString(_tokenKey, token);
  }

  @override
  Future<void> clearToken() async {
    _cachedToken = null;
    _hasLoaded = true;
    final prefs = await _getPrefs();
    await prefs.remove(_tokenKey);
  }
}
