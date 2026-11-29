import 'package:flutter/foundation.dart';
import '../core/errors/app_exception.dart';
import '../core/state/ui_state.dart';
import '../models/task_model.dart';
import '../repositories/contracts/task_repository.dart';

/// Controller manajemen tugas & kalkulasi progres kelompok/individu (`tasks`).
class TaskProvider extends ChangeNotifier {
  final TaskRepository _taskRepository;

  TaskProvider(this._taskRepository);

  UiState<List<TaskModel>> _allTasksState = const UiState.initial();
  UiState<List<TaskModel>> _groupTasksState = const UiState.initial();
  UiState<GroupProgressSummary> _progressState = const UiState.initial();
  UiState<TaskModel> _detailState = const UiState.initial();

  TaskStatus? _statusFilter;
  String _searchQuery = '';
  bool _onlyMyTasks = false;
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const {};

  UiState<List<TaskModel>> get allTasksState => _allTasksState;
  UiState<List<TaskModel>> get groupTasksState => _groupTasksState;
  UiState<GroupProgressSummary> get progressState => _progressState;
  UiState<TaskModel> get detailState => _detailState;

  List<TaskModel> get allTasks => _allTasksState.data ?? const [];
  List<TaskModel> get groupTasks => _groupTasksState.data ?? const [];
  TaskStatus? get statusFilter => _statusFilter;
  String get searchQuery => _searchQuery;
  bool get onlyMyTasks => _onlyMyTasks;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;
  Map<String, String> get fieldErrors => _fieldErrors;

  void reset() {
    _allTasksState = const UiState.initial();
    _groupTasksState = const UiState.initial();
    _progressState = const UiState.initial();
    _detailState = const UiState.initial();
    _statusFilter = null;
    _searchQuery = '';
    _onlyMyTasks = false;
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
    TaskStatus? status,
    bool clearStatus = false,
    String? searchQuery,
    bool? onlyMyTasks,
  }) {
    if (clearStatus) {
      _statusFilter = null;
    } else if (status != null) {
      _statusFilter = status;
    }
    if (searchQuery != null) {
      _searchQuery = searchQuery;
    }
    if (onlyMyTasks != null) {
      _onlyMyTasks = onlyMyTasks;
    }
    notifyListeners();
  }

  Future<void> loadAllTasks({bool silent = false}) async {
    if (!silent) {
      _allTasksState = UiState.loading(previousData: _allTasksState.data);
      notifyListeners();
    }

    try {
      final tasks = await _taskRepository.getAllMyTasks();
      _allTasksState =
          tasks.isEmpty ? UiState.empty(data: tasks) : UiState.success(tasks);
    } on AppException catch (e) {
      _allTasksState = UiState.error(
        e.message,
        previousData: _allTasksState.data,
      );
    } catch (_) {
      _allTasksState = UiState.error(
        'Gagal memuat daftar tugas.',
        previousData: _allTasksState.data,
      );
    }
    notifyListeners();
  }

  Future<void> loadGroupTasksAndProgress(
    String groupId, {
    bool silent = false,
  }) async {
    if (!silent) {
      _groupTasksState = const UiState.loading();
      _progressState = const UiState.loading();
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _taskRepository.getTasksByGroup(groupId),
        _taskRepository.getGroupProgress(groupId),
      ]);
      final tasks = results[0] as List<TaskModel>;
      final progress = results[1] as GroupProgressSummary;

      _groupTasksState =
          tasks.isEmpty ? UiState.empty(data: tasks) : UiState.success(tasks);
      _progressState = UiState.success(progress);
    } on AppException catch (e) {
      _groupTasksState = UiState.error(e.message);
      _progressState = UiState.error(e.message);
    } catch (_) {
      _groupTasksState = const UiState.error('Gagal memuat tugas kelompok.');
      _progressState = const UiState.error('Gagal memuat progres kelompok.');
    }
    notifyListeners();
  }

  Future<void> loadTaskDetail(String taskId, {bool silent = false}) async {
    if (!silent) {
      _detailState = const UiState.loading();
      notifyListeners();
    }

    try {
      final task = await _taskRepository.getTaskById(taskId);
      _detailState = UiState.success(task);
    } on AppException catch (e) {
      _detailState = UiState.error(e.message);
    } catch (_) {
      _detailState = const UiState.error('Gagal memuat detail tugas.');
    }
    notifyListeners();
  }

  Future<TaskModel?> createTask({
    required String groupId,
    required String title,
    String? description,
    String? assigneeId,
    TaskPriority priority = TaskPriority.medium,
    required DateTime dueDate,
  }) async {
    _setSubmitting(true);
    try {
      final created = await _taskRepository.createTask(
        groupId: groupId,
        title: title,
        description: description,
        assigneeId: assigneeId,
        priority: priority,
        dueDate: dueDate,
      );
      await Future.wait([
        loadAllTasks(silent: true),
        loadGroupTasksAndProgress(groupId, silent: true),
      ]);
      return created;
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

  Future<TaskModel?> updateTask({
    required String taskId,
    required String title,
    String? description,
    String? assigneeId,
    required TaskStatus status,
    required TaskPriority priority,
    required DateTime dueDate,
  }) async {
    _setSubmitting(true);
    try {
      final updated = await _taskRepository.updateTask(
        taskId: taskId,
        title: title,
        description: description,
        assigneeId: assigneeId,
        status: status,
        priority: priority,
        dueDate: dueDate,
      );
      _detailState = UiState.success(updated);
      await Future.wait([
        loadAllTasks(silent: true),
        loadGroupTasksAndProgress(updated.groupId, silent: true),
      ]);
      return updated;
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

  Future<TaskModel?> updateTaskStatus({
    required TaskModel task,
    required TaskStatus newStatus,
  }) async {
    try {
      final updated = await _taskRepository.updateTaskStatus(
        taskId: task.id,
        status: newStatus,
      );
      if (_detailState.data?.id == updated.id) {
        _detailState = UiState.success(updated);
      }
      await Future.wait([
        loadAllTasks(silent: true),
        loadGroupTasksAndProgress(updated.groupId, silent: true),
      ]);
      return updated;
    } on AppException catch (e) {
      _submitError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<TaskModel?> toggleTaskDone(TaskModel task) {
    final nextStatus = task.isDone ? TaskStatus.todo : TaskStatus.done;
    return updateTaskStatus(task: task, newStatus: nextStatus);
  }

  Future<bool> deleteTask(TaskModel task) async {
    _setSubmitting(true);
    try {
      await _taskRepository.deleteTask(task.id);
      if (_detailState.data?.id == task.id) {
        _detailState = const UiState.initial();
      }
      await Future.wait([
        loadAllTasks(silent: true),
        loadGroupTasksAndProgress(task.groupId, silent: true),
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

