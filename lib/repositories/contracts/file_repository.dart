import '../../models/file_model.dart';

/// Kontrak abstrak manajemen file repositori (`files`).
abstract interface class FileRepository {
  Future<List<FileModel>> getFiles({
    String? groupId,
    String? taskId,
    String? searchQuery,
  });

  Future<FileModel> uploadFile({
    required String groupId,
    String? taskId,
    required String fileName,
    required String mimeType,
    required int fileSizeBytes,
    List<int>? fileBytes,
    String? filePath,
  });

  Future<String> downloadFile(String fileId);

  Future<void> deleteFile(String fileId);
}
