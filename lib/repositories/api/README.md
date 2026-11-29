# Panduan Integrasi Laravel REST API (Sanctum)

Direktori ini disiapkan untuk implementasi produksi dari kontrak di `lib/repositories/contracts/`:
- `LaravelAuthRepository implements AuthRepository`
- `LaravelGroupRepository implements GroupRepository`
- `LaravelTaskRepository implements TaskRepository`
- `LaravelFileRepository implements FileRepository`

## Langkah Migrasi dari Mock ke Live API
1. Tambahkan package `dio` dan `flutter_secure_storage` ke `pubspec.yaml`.
2. Buat `DioApiClient implements ApiClient` (`lib/core/network/api_client.dart`) dengan header `Accept: application/json` dan interceptor `Authorization: Bearer <token>`.
3. Mapping HTTP status `422` Laravel ke `ValidationException.fromLaravelJson(response.data)`.
4. Ganti implementasi yang di-inject pada `MultiProvider` di `lib/app.dart` dari `Mock*Repository` ke `Laravel*Repository` tanpa mengubah kode layar UI maupun `Provider`.

