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

  String? _activeGroupId;
  String? _selectedGroupFilter;
  String _searchQuery = '';
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const {};
  bool _disposed = false;
  Future<void>? _inFlightAllFilesLoad;
  String? _inFlightFilterKey;

  UiState<List<FileModel>> get allFilesState => _allFilesState;
  UiState<List<FileModel>> get groupFilesState => _groupFilesState;
  List<FileModel> get allFiles => _allFilesState.data ?? const [];
  List<FileModel> get groupFiles => _groupFilesState.data ?? const [];
  String? get selectedGroupFilter => _selectedGroupFilter;
  String get searchQuery => _searchQuery;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;
  Map<String, String> get fieldErrors => _fieldErrors;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void reset() {
    _allFilesState = const UiState.initial();
    _groupFilesState = const UiState.initial();
    _activeGroupId = null;
    _selectedGroupFilter = null;
    _searchQuery = '';
    _isSubmitting = false;
    _submitError = null;
    _fieldErrors = const {};
    _inFlightAllFilesLoad = null;
    _inFlightFilterKey = null;
    _notify();
  }

  void clearSubmitErrors() {
    if (_submitError != null || _fieldErrors.isNotEmpty) {
      _submitError = null;
      _fieldErrors = const {};
      _notify();
    }
  }

  void clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      final updated = Map<String, String>.from(_fieldErrors)..remove(field);
      _fieldErrors = updated;
      _notify();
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
    _notify();
  }

  Future<void> loadAllFiles({bool silent = false, bool force = false}) {
    final filterKey = '${_selectedGroupFilter ?? ''}|$_searchQuery';
    if (!force &&
        _inFlightAllFilesLoad != null &&
        _inFlightFilterKey == filterKey) {
      return _inFlightAllFilesLoad!;
    }

    final future = _performLoadAllFiles(
      groupId: _selectedGroupFilter,
      searchQuery: _searchQuery,
      silent: silent,
    );
    _inFlightAllFilesLoad = future;
    _inFlightFilterKey = filterKey;
    future.whenComplete(() {
      if (_inFlightAllFilesLoad == future) {
        _inFlightAllFilesLoad = null;
        _inFlightFilterKey = null;
      }
    });
    return future;
  }

  Future<void> _performLoadAllFiles({
    required String? groupId,
    required String searchQuery,
    required bool silent,
  }) async {
    if (!silent) {
      _allFilesState = UiState.loading(previousData: _allFilesState.data);
      _notify();
    }

    try {
      final files = await _fileRepository.getFiles(
        groupId: groupId,
        searchQuery: searchQuery,
      );
      if (groupId == _selectedGroupFilter && searchQuery == _searchQuery) {
        _allFilesState = _toListState(files);
      }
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
    _notify();
  }

  Future<void> loadGroupFiles(String groupId, {bool silent = false}) async {
    _activeGroupId = groupId;
    if (!silent) {
      _groupFilesState = const UiState.loading();
      _notify();
    }

    try {
      final files = await _fileRepository.getFiles(groupId: groupId);
      if (_activeGroupId == groupId) {
        _groupFilesState = _toListState(files);
      }
    } on AppException catch (e) {
      if (_activeGroupId == groupId) {
        _groupFilesState = UiState.error(e.message);
      }
    } catch (_) {
      if (_activeGroupId == groupId) {
        _groupFilesState = const UiState.error('Gagal memuat file kelompok.');
      }
    }
    _notify();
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
      if (_matchesActiveAllFilter(uploaded)) {
        final existingAll = _allFilesState.data;
        if (existingAll != null) {
          _allFilesState = _toListState([uploaded, ...existingAll]);
        } else if (_allFilesState.isEmpty) {
          _allFilesState = UiState.success([uploaded]);
        }
      }
      if (_activeGroupId == groupId && _groupFilesState.data != null) {
        _groupFilesState = _toListState([uploaded, ..._groupFilesState.data!]);
      }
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
      _notify();
      return null;
    }
  }

  Future<bool> deleteFile(FileModel file) async {
    _setSubmitting(true);
    try {
      await _fileRepository.deleteFile(file.id);
      if (_allFilesState.hasData) {
        _allFilesState = _toListState(
          _allFilesState.data!.where((f) => f.id != file.id).toList(),
        );
      }
      if (_activeGroupId == file.groupId && _groupFilesState.hasData) {
        _groupFilesState = _toListState(
          _groupFilesState.data!.where((f) => f.id != file.id).toList(),
        );
      }
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  bool _matchesActiveAllFilter(FileModel file) {
    if (_selectedGroupFilter != null && file.groupId != _selectedGroupFilter) {
      return false;
    }
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return file.fileName.toLowerCase().contains(q) ||
        (file.groupName?.toLowerCase().contains(q) ?? false);
  }

  UiState<List<FileModel>> _toListState(List<FileModel> files) {
    return files.isEmpty ? UiState.empty(data: files) : UiState.success(files);
  }

  void _setSubmitting(bool loading) {
    _isSubmitting = loading;
    if (loading) {
      _submitError = null;
      _fieldErrors = const {};
    }
    _notify();
  }
}

