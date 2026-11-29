import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../errors/app_exception.dart';
import 'api_client.dart';
import 'token_storage.dart';

/// Implementasi HTTP Client berbasis `Dio` untuk Laravel REST API + Sanctum Bearer Token.
class DioApiClient implements ApiClient {
  final Dio _dio;
  final TokenStorage _tokenStorage;

  DioApiClient(
    this._tokenStorage, {
    String? baseUrl,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? ApiEndpoints.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                sendTimeout: const Duration(seconds: 30),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      return _normalizeResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _dio.post<dynamic>(path, data: body);
      return _normalizeResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required FormData formData,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
        onSendProgress: onSendProgress,
      );
      return _normalizeResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _dio.put<dynamic>(path, data: body);
      return _normalizeResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(path, data: body);
      return _normalizeResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await _dio.delete<dynamic>(path);
      return _normalizeResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Map<String, dynamic> _normalizeResponse(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }

  AppException _mapDioException(DioException e) {
    final statusCode = e.response?.statusCode;
    final data = e.response?.data;
    final map = data is Map<String, dynamic>
        ? data
        : (data is Map ? Map<String, dynamic>.from(data) : null);
    final serverMessage = map?['message'] as String?;

    if (statusCode == 422 && map != null) {
      return ValidationException.fromLaravelJson(map);
    }
    if (statusCode == 401) {
      _tokenStorage.clearToken();
      return UnauthorizedException(
        serverMessage ?? 'Sesi Anda telah berakhir. Silakan login kembali.',
      );
    }
    if (statusCode == 403) {
      return ForbiddenException(
        serverMessage ?? 'Anda tidak memiliki izin untuk melakukan aksi ini.',
      );
    }
    if (statusCode == 404) {
      return NotFoundException(
        serverMessage ?? 'Data yang diminta tidak ditemukan.',
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const NetworkException(
        'Tidak dapat terhubung ke server Laravel. Pastikan server berjalan dan URL sudah sesuai.',
      );
    }
    return NetworkException(
      serverMessage ?? 'Terjadi kesalahan pada server (${statusCode ?? '-'}).',
      statusCode,
    );
  }
}

