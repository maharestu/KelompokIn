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

  String? _activeGroupId;
  TaskStatus? _statusFilter;
  String _searchQuery = '';
  bool _onlyMyTasks = false;
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const {};
  bool _disposed = false;
  Future<void>? _inFlightAllTasksLoad;
  final Map<String, int> _statusUpdateSeq = {};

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
    _allTasksState = const UiState.initial();
    _groupTasksState = const UiState.initial();
    _progressState = const UiState.initial();
    _detailState = const UiState.initial();
    _activeGroupId = null;
    _statusFilter = null;
    _searchQuery = '';
    _onlyMyTasks = false;
    _isSubmitting = false;
    _submitError = null;
    _fieldErrors = const {};
    _inFlightAllTasksLoad = null;
    _statusUpdateSeq.clear();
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
    _notify();
  }

  Future<void> loadAllTasks({bool silent = false, bool force = false}) {
    if (!force && _inFlightAllTasksLoad != null) {
      return _inFlightAllTasksLoad!;
    }

    final future = _performLoadAllTasks(silent: silent);
    _inFlightAllTasksLoad = future;
    future.whenComplete(() {
      if (_inFlightAllTasksLoad == future) {
        _inFlightAllTasksLoad = null;
      }
    });
    return future;
  }

  Future<void> _performLoadAllTasks({required bool silent}) async {
    if (!silent) {
      _allTasksState = UiState.loading(previousData: _allTasksState.data);
      _notify();
    }

    try {
      final tasks = await _taskRepository.getAllMyTasks();
      _allTasksState = _toListState(tasks);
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
    _notify();
  }

  Future<void> loadGroupTasksAndProgress(
    String groupId, {
    bool silent = false,
  }) async {
    _activeGroupId = groupId;
    if (!silent) {
      _groupTasksState = const UiState.loading();
      _progressState = const UiState.loading();
      _notify();
    }

    try {
      final results = await Future.wait([
        _taskRepository.getTasksByGroup(groupId),
        _taskRepository.getGroupProgress(groupId),
      ]);
      final tasks = results[0] as List<TaskModel>;
      final progress = results[1] as GroupProgressSummary;

      if (_activeGroupId == groupId) {
        _groupTasksState = _toListState(tasks);
        _progressState = UiState.success(progress);
      }
    } on AppException catch (e) {
      if (_activeGroupId == groupId) {
        _groupTasksState = UiState.error(e.message);
        _progressState = UiState.error(e.message);
      }
    } catch (_) {
      if (_activeGroupId == groupId) {
        _groupTasksState = const UiState.error('Gagal memuat tugas kelompok.');
        _progressState = const UiState.error('Gagal memuat progres kelompok.');
      }
    }
    _notify();
  }

  Future<void> loadTaskDetail(String taskId, {bool silent = false}) async {
    if (!silent) {
      _detailState = const UiState.loading();
      _notify();
    }

    try {
      final task = await _taskRepository.getTaskById(taskId);
      _detailState = UiState.success(task);
    } on AppException catch (e) {
      _detailState = UiState.error(e.message);
    } catch (_) {
      _detailState = const UiState.error('Gagal memuat detail tugas.');
    }
    _notify();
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
      _allTasksState = _upsertTaskInState(
        _allTasksState,
        created,
        insertIfMissing: true,
        insertWhenUninitialized: _allTasksState.hasData,
      );
      if (_activeGroupId == groupId) {
        _groupTasksState = _upsertTaskInState(
          _groupTasksState,
          created,
          insertIfMissing: true,
          insertWhenUninitialized: _groupTasksState.hasData,
        );
        _applyProgressDelta(groupId: groupId, newTask: created);
      }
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
    final oldTask = _findCachedTask(taskId);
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
      final merged = _mergeTaskMetadata(updated, oldTask);
      _applyTaskUpdatedLocally(oldTask: oldTask, newTask: merged);
      return merged;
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

  /// Pembaruan status cepat secara optimistik: UI langsung berubah seketika,
  /// lalu disinkronkan ke repository dan di-rollback otomatis jika gagal.
  Future<TaskModel?> updateTaskStatus({
    required TaskModel task,
    required TaskStatus newStatus,
  }) async {
    final seq = (_statusUpdateSeq[task.id] ?? 0) + 1;
    _statusUpdateSeq[task.id] = seq;

    final prevAllTasks = _allTasksState;
    final prevGroupTasks = _groupTasksState;
    final prevProgress = _progressState;
    final prevDetail = _detailState;

    final now = DateTime.now();
    final optimisticTask = task.copyWith(
      status: newStatus,
      completedAt: newStatus == TaskStatus.done ? (task.completedAt ?? now) : null,
      clearCompletedAt: newStatus != TaskStatus.done,
      updatedAt: now,
    );

    _submitError = null;
    _applyTaskUpdatedLocally(oldTask: task, newTask: optimisticTask);
    _notify();

    try {
      final updated = await _taskRepository.updateTaskStatus(
        taskId: task.id,
        status: newStatus,
      );
      final merged = _mergeTaskMetadata(updated, task);
      if (_statusUpdateSeq[task.id] == seq) {
        _applyTaskUpdatedLocally(oldTask: optimisticTask, newTask: merged);
        _notify();
      }
      return merged;
    } on AppException catch (e) {
      if (_statusUpdateSeq[task.id] == seq) {
        _allTasksState = prevAllTasks;
        _groupTasksState = prevGroupTasks;
        _progressState = prevProgress;
        _detailState = prevDetail;
        _submitError = e.message;
        _notify();
      }
      return null;
    } catch (_) {
      if (_statusUpdateSeq[task.id] == seq) {
        _allTasksState = prevAllTasks;
        _groupTasksState = prevGroupTasks;
        _progressState = prevProgress;
        _detailState = prevDetail;
        _submitError = 'Gagal memperbarui status tugas.';
        _notify();
      }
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
      _allTasksState = _removeTaskFromState(_allTasksState, task.id);
      if (_activeGroupId == task.groupId) {
        _groupTasksState = _removeTaskFromState(_groupTasksState, task.id);
        _applyProgressDelta(groupId: task.groupId, oldTask: task);
      }
      if (_detailState.data?.id == task.id) {
        _detailState = const UiState.initial();
      }
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  /// Melepas penanggung jawab dari cache tugas lokal ketika anggota dikeluarkan.
  void clearAssigneeLocally({
    required String groupId,
    required String userId,
  }) {
    TaskModel clearIfMatch(TaskModel t) {
      if (t.groupId == groupId && t.assigneeId == userId) {
        return t.copyWith(clearAssignee: true, clearAssigneeModel: true);
      }
      return t;
    }

    var changed = false;
    if (_allTasksState.hasData) {
      _allTasksState = _toListState(
        _allTasksState.data!.map(clearIfMatch).toList(),
      );
      changed = true;
    }
    if (_activeGroupId == groupId && _groupTasksState.hasData) {
      _groupTasksState = _toListState(
        _groupTasksState.data!.map(clearIfMatch).toList(),
      );
      changed = true;
    }
    final detail = _detailState.data;
    if (detail != null &&
        detail.groupId == groupId &&
        detail.assigneeId == userId) {
      _detailState = UiState.success(clearIfMatch(detail));
      changed = true;
    }
    final summary = _progressState.data;
    if (_activeGroupId == groupId && summary != null) {
      _progressState = UiState.success(
        GroupProgressSummary(
          groupId: summary.groupId,
          totalTasks: summary.totalTasks,
          completedTasks: summary.completedTasks,
          inProgressTasks: summary.inProgressTasks,
          todoTasks: summary.todoTasks,
          memberProgress: summary.memberProgress
              .where((m) => m.user.id != userId)
              .toList(),
        ),
      );
      changed = true;
    }
    if (changed) _notify();
  }

  TaskModel? _findCachedTask(String taskId) {
    if (_detailState.data?.id == taskId) return _detailState.data;
    for (final t in _groupTasksState.data ?? const <TaskModel>[]) {
      if (t.id == taskId) return t;
    }
    for (final t in _allTasksState.data ?? const <TaskModel>[]) {
      if (t.id == taskId) return t;
    }
    return null;
  }

  TaskModel _mergeTaskMetadata(TaskModel updated, TaskModel? fallback) {
    if (fallback == null) return updated;
    return updated.copyWith(
      groupName: updated.groupName ?? fallback.groupName,
      assignee: updated.assignee ??
          (updated.assigneeId == fallback.assigneeId ? fallback.assignee : null),
    );
  }

  void _applyTaskUpdatedLocally({
    required TaskModel? oldTask,
    required TaskModel newTask,
  }) {
    _allTasksState = _upsertTaskInState(_allTasksState, newTask);
    if (_activeGroupId == newTask.groupId) {
      _groupTasksState = _upsertTaskInState(_groupTasksState, newTask);
      _applyProgressDelta(
        groupId: newTask.groupId,
        oldTask: oldTask,
        newTask: newTask,
      );
    }
    if (_detailState.data?.id == newTask.id) {
      _detailState = UiState.success(newTask);
    }
  }

  UiState<List<TaskModel>> _toListState(List<TaskModel> tasks) {
    return tasks.isEmpty ? UiState.empty(data: tasks) : UiState.success(tasks);
  }

  UiState<List<TaskModel>> _upsertTaskInState(
    UiState<List<TaskModel>> state,
    TaskModel task, {
    bool insertIfMissing = false,
    bool insertWhenUninitialized = false,
  }) {
    final existing = state.data;
    if (existing == null) {
      if (insertWhenUninitialized) {
        return UiState.success([task]);
      }
      return state;
    }

    final index = existing.indexWhere((t) => t.id == task.id);
    final updated = List<TaskModel>.from(existing);
    if (index != -1) {
      updated[index] = task;
    } else if (insertIfMissing) {
      updated.insert(0, task);
    } else {
      return state;
    }
    return _toListState(updated);
  }

  UiState<List<TaskModel>> _removeTaskFromState(
    UiState<List<TaskModel>> state,
    String taskId,
  ) {
    final existing = state.data;
    if (existing == null) return state;
    final updated = existing.where((t) => t.id != taskId).toList();
    return _toListState(updated);
  }

  void _applyProgressDelta({
    required String groupId,
    TaskModel? oldTask,
    TaskModel? newTask,
  }) {
    final summary = _progressState.data;
    if (summary == null || summary.groupId != groupId) return;

    var total = summary.totalTasks;
    var completed = summary.completedTasks;
    var inProgress = summary.inProgressTasks;
    var todo = summary.todoTasks;

    if (oldTask != null) {
      total -= 1;
      switch (oldTask.status) {
        case TaskStatus.done:
          completed -= 1;
        case TaskStatus.inProgress:
          inProgress -= 1;
        case TaskStatus.todo:
          todo -= 1;
      }
    }

    if (newTask != null) {
      total += 1;
      switch (newTask.status) {
        case TaskStatus.done:
          completed += 1;
        case TaskStatus.inProgress:
          inProgress += 1;
        case TaskStatus.todo:
          todo += 1;
      }
    }

    final updatedMembers = summary.memberProgress.map((item) {
      var mTotal = item.totalTasks;
      var mDone = item.completedTasks;
      if (oldTask != null && oldTask.assigneeId == item.user.id) {
        mTotal -= 1;
        if (oldTask.isDone) mDone -= 1;
      }
      if (newTask != null && newTask.assigneeId == item.user.id) {
        mTotal += 1;
        if (newTask.isDone) mDone += 1;
      }
      return MemberProgressItem(
        user: item.user,
        isOwner: item.isOwner,
        totalTasks: mTotal < 0 ? 0 : mTotal,
        completedTasks: mDone < 0 ? 0 : mDone,
      );
    }).toList();

    _progressState = UiState.success(
      GroupProgressSummary(
        groupId: summary.groupId,
        totalTasks: total < 0 ? 0 : total,
        completedTasks: completed < 0 ? 0 : completed,
        inProgressTasks: inProgress < 0 ? 0 : inProgress,
        todoTasks: todo < 0 ? 0 : todo,
        memberProgress: updatedMembers,
      ),
    );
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

