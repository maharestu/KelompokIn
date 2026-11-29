import 'package:flutter/foundation.dart';
import '../core/errors/app_exception.dart';
import '../core/state/ui_state.dart';
import '../models/file_model.dart';
import '../repositories/contracts/file_repository.dart';

/// Controller manajemen repositori file (`files`).
class FileProvider extends ChangeNotifier {
  final FileRepository _fileRepository;

  FileProvider(this._fileRepository);

  UiState<List<FileModel>> _allFilesState = const UiState.initial();
  UiState<List<FileModel>> _groupFilesState = const UiState.initial();

  String? _selectedGroupFilter;
  String _searchQuery = '';
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const {};

  UiState<List<FileModel>> get allFilesState => _allFilesState;
  UiState<List<FileModel>> get groupFilesState => _groupFilesState;
  List<FileModel> get allFiles => _allFilesState.data ?? const [];
  List<FileModel> get groupFiles => _groupFilesState.data ?? const [];
  String? get selectedGroupFilter => _selectedGroupFilter;
  String get searchQuery => _searchQuery;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;
  Map<String, String> get fieldErrors => _fieldErrors;

  void reset() {
    _allFilesState = const UiState.initial();
    _groupFilesState = const UiState.initial();
    _selectedGroupFilter = null;
    _searchQuery = '';
    _isSubmitting = false;
    _submitError = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  void clearSubmitErrors() {
    if (_submitError != null || _fieldErrors.isNotEmpty) {
      _submitError = null;
      _fieldErrors = const {};
      notifyListeners();
    }
  }

  void clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      final updated = Map<String, String>.from(_fieldErrors)..remove(field);
      _fieldErrors = updated;
      notifyListeners();
    }
  }

  void setFilters({
    String? groupId,
    bool clearGroup = false,
    String? searchQuery,
  }) {
    if (clearGroup) {
      _selectedGroupFilter = null;
    } else if (groupId != null) {
      _selectedGroupFilter = groupId;
    }
    if (searchQuery != null) {
      _searchQuery = searchQuery;
    }
    notifyListeners();
  }

  Future<void> loadAllFiles({bool silent = false}) async {
    if (!silent) {
      _allFilesState = UiState.loading(previousData: _allFilesState.data);
      notifyListeners();
    }

    try {
      final files = await _fileRepository.getFiles(
        groupId: _selectedGroupFilter,
        searchQuery: _searchQuery,
      );
      _allFilesState =
          files.isEmpty ? UiState.empty(data: files) : UiState.success(files);
    } on AppException catch (e) {
      _allFilesState = UiState.error(
        e.message,
        previousData: _allFilesState.data,
      );
    } catch (_) {
      _allFilesState = UiState.error(
        'Gagal memuat daftar file.',
        previousData: _allFilesState.data,
      );
    }
    notifyListeners();
  }

  Future<void> loadGroupFiles(String groupId, {bool silent = false}) async {
    if (!silent) {
      _groupFilesState = const UiState.loading();
      notifyListeners();
    }

    try {
      final files = await _fileRepository.getFiles(groupId: groupId);
      _groupFilesState =
          files.isEmpty ? UiState.empty(data: files) : UiState.success(files);
    } on AppException catch (e) {
      _groupFilesState = UiState.error(e.message);
    } catch (_) {
      _groupFilesState = const UiState.error('Gagal memuat file kelompok.');
    }
    notifyListeners();
  }

  Future<FileModel?> uploadFile({
    required String groupId,
    String? taskId,
    required String fileName,
    required String mimeType,
    required int fileSizeBytes,
    List<int>? fileBytes,
    String? filePath,
  }) async {
    _setSubmitting(true);
    try {
      final uploaded = await _fileRepository.uploadFile(
        groupId: groupId,
        taskId: taskId,
        fileName: fileName,
        mimeType: mimeType,
        fileSizeBytes: fileSizeBytes,
        fileBytes: fileBytes,
        filePath: filePath,
      );
      await Future.wait([
        loadAllFiles(silent: true),
        loadGroupFiles(groupId, silent: true),
      ]);
      return uploaded;
    } on ValidationException catch (e) {
      _submitError = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return null;
    } on AppException catch (e) {
      _submitError = e.message;
      return null;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<String?> downloadFile(String fileId) async {
    try {
      return await _fileRepository.downloadFile(fileId);
    } on AppException catch (e) {
      _submitError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteFile(FileModel file) async {
    _setSubmitting(true);
    try {
      await _fileRepository.deleteFile(file.id);
      await Future.wait([
        loadAllFiles(silent: true),
        loadGroupFiles(file.groupId, silent: true),
      ]);
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  void _setSubmitting(bool loading) {
    _isSubmitting = loading;
    if (loading) {
      _submitError = null;
      _fieldErrors = const {};
    }
    notifyListeners();
  }
}

