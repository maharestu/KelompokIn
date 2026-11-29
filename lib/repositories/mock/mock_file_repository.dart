import '../../core/errors/app_exception.dart';
import '../../core/utils/file_formatter.dart';
import '../../models/file_model.dart';
import '../contracts/file_repository.dart';
import 'mock_seed_data.dart';

class MockFileRepository implements FileRepository {
  final MockSeedData _store;
  final Duration delay;

  MockFileRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 450),
  });

  String _requireUserId() {
    final userId = _store.currentUserId;
    if (userId == null) throw const UnauthorizedException();
    return userId;
  }

  @override
  Future<List<FileModel>> getFiles({
    String? groupId,
    String? taskId,
    String? searchQuery,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final myGroupIds = _store.members
        .where((m) => m.userId == userId)
        .map((m) => m.groupId)
        .toSet();

    var results = _store.files
        .where((f) => myGroupIds.contains(f.groupId))
        .map(_store.hydrateFile)
        .toList();

    if (groupId != null && groupId.isNotEmpty) {
      results = results.where((f) => f.groupId == groupId).toList();
    }
    if (taskId != null && taskId.isNotEmpty) {
      results = results.where((f) => f.taskId == taskId).toList();
    }

    final query = searchQuery?.trim().toLowerCase() ?? '';
    if (query.isNotEmpty) {
      results = results
          .where(
            (f) =>
                f.fileName.toLowerCase().contains(query) ||
                (f.groupName?.toLowerCase().contains(query) ?? false),
          )
          .toList();
    }

    results.sort(
      (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
        a.createdAt ?? DateTime(0),
      ),
    );
    return results;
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
    await Future.delayed(delay);
    final userId = _requireUserId();

    final errors = <String, List<String>>{};
    if (groupId.isEmpty || !_store.isUserMemberOf(groupId, userId)) {
      errors['group_id'] = ['Pilih kelompok tujuan yang valid.'];
    }
    if (fileName.trim().isEmpty) {
      errors['file_name'] = ['Nama file wajib diisi.'];
    }
    if (!FileFormatter.isWithinSizeLimit(fileSizeBytes)) {
      errors['file_size_bytes'] = [
        'Ukuran file melebihi batas maksimal ${FileFormatter.maxUploadLabel}.',
      ];
    }

    if (errors.isNotEmpty) {
      throw ValidationException('Upload file gagal.', errors: errors);
    }

    final now = DateTime.now();
    final cleanName = fileName.trim();
    final newFile = FileModel(
      id: 'file_${now.millisecondsSinceEpoch}',
      groupId: groupId,
      uploadedBy: userId,
      taskId: taskId,
      fileName: cleanName,
      filePath: 'groups/$groupId/$cleanName',
      fileUrl: 'https://storage.kelompokin.local/$groupId/$cleanName',
      mimeType: mimeType,
      fileSizeBytes: fileSizeBytes,
      createdAt: now,
      updatedAt: now,
    );

    _store.files.insert(0, newFile);
    return _store.hydrateFile(newFile);
  }

  @override
  Future<String> downloadFile(String fileId) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final userId = _requireUserId();

    for (final file in _store.files) {
      if (file.id == fileId) {
        if (!_store.isUserMemberOf(file.groupId, userId)) {
          throw const ForbiddenException();
        }
        return file.fileUrl ?? file.filePath;
      }
    }
    throw const NotFoundException('File tidak ditemukan.');
  }

  @override
  Future<void> deleteFile(String fileId) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final index = _store.files.indexWhere((f) => f.id == fileId);
    if (index == -1) {
      throw const NotFoundException('File tidak ditemukan.');
    }

    final file = _store.files[index];
    final isUploader = file.uploadedBy == userId;
    final isOwner = _store.isUserOwnerOf(file.groupId, userId);

    if (!isUploader && !isOwner) {
      throw const ForbiddenException(
        'Hanya pengunggah atau Pemilik Kelompok yang dapat menghapus file ini.',
      );
    }

    _store.files.removeAt(index);
  }
}

