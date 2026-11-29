/// Kontrak penyimpanan Bearer Token Laravel Sanctum.
/// Saat ini menggunakan implementasi in-memory untuk mock/development;
/// saat integrasi produksi, ganti dengan `flutter_secure_storage`.
abstract interface class TokenStorage {
  Future<String?> getToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
}

/// Implementasi penyimpanan token sementara di memori untuk mode Mock.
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

