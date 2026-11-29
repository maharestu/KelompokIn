import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/dio_api_client.dart';
import '../../core/utils/file_formatter.dart';
import '../../models/file_model.dart';
import '../contracts/file_repository.dart';

/// Implementasi `FileRepository` terhubung ke Laravel REST API (`multipart/form-data`).
class LaravelFileRepository implements FileRepository {
  final DioApiClient _client;

  LaravelFileRepository(this._client);

  @override
  Future<List<FileModel>> getFiles({
    String? groupId,
    String? taskId,
    String? searchQuery,
  }) async {
    final params = <String, dynamic>{};
    if (groupId != null && groupId.isNotEmpty) {
      params['group_id'] = groupId;
    }
    if (taskId != null && taskId.isNotEmpty) {
      params['task_id'] = taskId;
    }
    final query = searchQuery?.trim() ?? '';
    if (query.isNotEmpty) {
      params['search'] = query;
    }

    final json = await _client.get(
      ApiEndpoints.files,
      queryParameters: params.isEmpty ? null : params,
    );
    final items = json['data'] as List<dynamic>? ?? const [];
    return items
        .map((e) => FileModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<FileModel> uploadFile({
    required String groupId,
    String? taskId,
    required String fileName,
    required String mimeType,
    required int fileSizeBytes,
    List<int>? fileBytes,
    String? filePath,
  }) async {
    final cleanName = fileName.trim();

    if (!FileFormatter.isWithinSizeLimit(fileSizeBytes)) {
      throw const ValidationException(
        'Upload file gagal.',
        errors: {
          'file': [
            'Ukuran file melebihi batas maksimal ${FileFormatter.maxUploadLabel}.',
          ],
        },
      );
    }

    final MultipartFile multipartFile;
    if (fileBytes != null) {
      multipartFile = MultipartFile.fromBytes(
        fileBytes,
        filename: cleanName,
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      multipartFile = await MultipartFile.fromFile(
        filePath,
        filename: cleanName,
      );
    } else {
      // Fallback jika dipanggil dari preset simulasi tanpa picker fisik
      multipartFile = MultipartFile.fromBytes(
        utf8.encode('KelompokIn upload placeholder: $cleanName'),
        filename: cleanName,
      );
    }

    final formData = FormData.fromMap({
      'group_id': int.tryParse(groupId) ?? groupId,
      if (taskId != null && taskId.isNotEmpty)
        'task_id': int.tryParse(taskId) ?? taskId,
      'file': multipartFile,
    });

    final json = await _client.postMultipart(
      ApiEndpoints.files,
      formData: formData,
    );
    return FileModel.fromJson(json);
  }

  @override
  Future<String> downloadFile(String fileId) async {
    final json = await _client.get(ApiEndpoints.fileDetail(fileId));
    final file = FileModel.fromJson(json);
    return file.fileUrl ?? '${ApiEndpoints.baseUrl}${ApiEndpoints.downloadFile(fileId)}';
  }

  @override
  Future<void> deleteFile(String fileId) async {
    await _client.delete(ApiEndpoints.fileDetail(fileId));
  }
}

