/// Kontrak abstrak HTTP Client untuk komunikasi ke Laravel REST API.
/// Pada fase integrasi backend, implementasikan class ini menggunakan `Dio`
/// dengan interceptor `Authorization: Bearer <sanctum_token>` dan `Accept: application/json`.
abstract interface class ApiClient {
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  });

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  });

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  });

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  });

  Future<Map<String, dynamic>> delete(String path);
}

