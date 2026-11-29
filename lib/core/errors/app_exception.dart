/// Base exception untuk lapisan repository/API agar UI menangani error secara seragam.
sealed class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Error validasi field khas Laravel HTTP 422 Unprocessable Entity.
/// Contoh JSON Laravel:
/// `{ "message": "Data tidak valid.", "errors": { "email": ["Email sudah digunakan."] } }`
class ValidationException extends AppException {
  final Map<String, List<String>> errors;

  const ValidationException(
    super.message, {
    required this.errors,
    super.statusCode = 422,
  });

  factory ValidationException.fromLaravelJson(Map<String, dynamic> json) {
    final rawErrors = json['errors'] as Map<String, dynamic>? ?? const {};
    final parsed = <String, List<String>>{};
    for (final entry in rawErrors.entries) {
      if (entry.value is List) {
        parsed[entry.key] =
            (entry.value as List).map((e) => e.toString()).toList();
      } else if (entry.value != null) {
        parsed[entry.key] = [entry.value.toString()];
      }
    }
    return ValidationException(
      (json['message'] as String?) ?? 'Validasi data gagal.',
      errors: parsed,
    );
  }

  /// Mengambil pesan error pertama untuk sebuah key field `snake_case`.
  String? firstErrorFor(String field) {
    final list = errors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  /// Mengonversi map list menjadi map tunggal `field -> errorText` untuk form UI.
  Map<String, String> toSingleErrorMap() {
    return {
      for (final entry in errors.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value.first,
    };
  }
}

/// Error autentikasi / token kadaluarsa (HTTP 401).
class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Sesi Anda telah berakhir. Silakan login kembali.',
  ]) : super(statusCode: 401);
}

/// Error hak akses peran (HTTP 403), misalnya anggota biasa mencoba edit/hapus grup.
class ForbiddenException extends AppException {
  const ForbiddenException([
    super.message = 'Anda tidak memiliki izin untuk melakukan aksi ini.',
  ]) : super(statusCode: 403);
}

/// Error resource tidak ditemukan (HTTP 404).
class NotFoundException extends AppException {
  const NotFoundException([
    super.message = 'Data yang diminta tidak ditemukan.',
  ]) : super(statusCode: 404);
}

/// Error koneksi jaringan atau server (500 / timeout).
class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Terjadi gangguan koneksi. Periksa internet Anda dan coba lagi.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

