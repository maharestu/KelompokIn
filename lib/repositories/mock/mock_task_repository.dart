import '../../core/errors/app_exception.dart';
import '../../models/task_model.dart';
import '../contracts/task_repository.dart';
import 'mock_seed_data.dart';

class MockTaskRepository implements TaskRepository {
  final MockSeedData _store;
  final Duration delay;

  MockTaskRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 350),
  });

  String _requireUserId() {
    final userId = _store.currentUserId;
    if (userId == null) throw const UnauthorizedException();
    return userId;
  }

  @override
  Future<List<TaskModel>> getAllMyTasks({
    String? groupId,
    TaskStatus? status,
    String? searchQuery,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final myGroupIds = _store.members
        .where((m) => m.userId == userId)
        .map((m) => m.groupId)
        .toSet();

    var results = _store.tasks
        .where((t) => myGroupIds.contains(t.groupId))
        .map(_store.hydrateTask)
        .toList();

    if (groupId != null && groupId.isNotEmpty) {
      results = results.where((t) => t.groupId == groupId).toList();
    }
    if (status != null) {
      results = results.where((t) => t.status == status).toList();
    }
    final query = searchQuery?.trim().toLowerCase() ?? '';
    if (query.isNotEmpty) {
      results = results
          .where(
            (t) =>
                t.title.toLowerCase().contains(query) ||
                (t.description?.toLowerCase().contains(query) ?? false) ||
                (t.groupName?.toLowerCase().contains(query) ?? false),
          )
          .toList();
    }

    // Urutkan tugas belum selesai terlebih dahulu berdasarkan deadline terdekat
    results.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });
    return results;
  }

  @override
  Future<List<TaskModel>> getTasksByGroup(String groupId) async {
    return getAllMyTasks(groupId: groupId);
  }

  @override
  Future<TaskModel> getTaskById(String taskId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final userId = _requireUserId();

    for (final task in _store.tasks) {
      if (task.id == taskId) {
        if (!_store.isUserMemberOf(task.groupId, userId)) {
          throw const ForbiddenException();
        }
        return _store.hydrateTask(task);
      }
    }
    throw const NotFoundException('Tugas tidak ditemukan.');
  }

  @override
  Future<TaskModel> createTask({
    required String groupId,
    required String title,
    String? description,
    String? assigneeId,
    TaskPriority priority = TaskPriority.medium,
    required DateTime dueDate,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    if (!_store.isUserMemberOf(groupId, userId)) {
      throw const ForbiddenException('Anda bukan anggota kelompok ini.');
    }

    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw const ValidationException(
        'Judul tugas wajib diisi.',
        errors: {
          'title': ['Judul tugas tidak boleh kosong.'],
        },
      );
    }

    final now = DateTime.now();
    final newTask = TaskModel(
      id: 'task_${now.millisecondsSinceEpoch}',
      groupId: groupId,
      assigneeId: assigneeId,
      createdBy: userId,
      title: trimmedTitle,
      description: description?.trim().isEmpty ?? true
          ? null
          : description!.trim(),
      status: TaskStatus.todo,
      priority: priority,
      dueDate: dueDate,
      createdAt: now,
      updatedAt: now,
    );

    _store.tasks.insert(0, newTask);
    return _store.hydrateTask(newTask);
  }

  @override
  Future<TaskModel> updateTask({
    required String taskId,
    required String title,
    String? description,
    String? assigneeId,
    required TaskStatus status,
    required TaskPriority priority,
    required DateTime dueDate,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final index = _store.tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) {
      throw const NotFoundException('Tugas tidak ditemukan.');
    }

    final existing = _store.tasks[index];
    if (!_store.isUserMemberOf(existing.groupId, userId)) {
      throw const ForbiddenException();
    }

    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw const ValidationException(
        'Judul tugas wajib diisi.',
        errors: {
          'title': ['Judul tugas tidak boleh kosong.'],
        },
      );
    }

    final now = DateTime.now();
    final updated = existing.copyWith(
      title: trimmedTitle,
      description: description?.trim().isEmpty ?? true
          ? null
          : description!.trim(),
      assigneeId: assigneeId,
      clearAssignee: assigneeId == null,
      status: status,
      priority: priority,
      dueDate: dueDate,
      completedAt: status == TaskStatus.done ? (existing.completedAt ?? now) : null,
      clearCompletedAt: status != TaskStatus.done,
      updatedAt: now,
    );

    _store.tasks[index] = updated;
    return _store.hydrateTask(updated);
  }

  @override
  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required TaskStatus status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final userId = _requireUserId();

    final index = _store.tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) {
      throw const NotFoundException('Tugas tidak ditemukan.');
    }

    final existing = _store.tasks[index];
    if (!_store.isUserMemberOf(existing.groupId, userId)) {
      throw const ForbiddenException();
    }

    final now = DateTime.now();
    final updated = existing.copyWith(
      status: status,
      completedAt: status == TaskStatus.done ? now : null,
      clearCompletedAt: status != TaskStatus.done,
      updatedAt: now,
    );

    _store.tasks[index] = updated;
    return _store.hydrateTask(updated);
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final index = _store.tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) {
      throw const NotFoundException('Tugas tidak ditemukan.');
    }

    final existing = _store.tasks[index];
    if (!_store.isUserMemberOf(existing.groupId, userId)) {
      throw const ForbiddenException();
    }

    _store.tasks.removeAt(index);
  }

  @override
  Future<GroupProgressSummary> getGroupProgress(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final userId = _requireUserId();

    if (!_store.isUserMemberOf(groupId, userId)) {
      throw const ForbiddenException();
    }

    final groupTasks = _store.tasks.where((t) => t.groupId == groupId).toList();
    final groupMembers =
        _store.members.where((m) => m.groupId == groupId).toList();

    final memberProgress = <MemberProgressItem>[];
    for (final member in groupMembers) {
      final user = _store.findUserById(member.userId);
      if (user == null) continue;
      final assigned =
          groupTasks.where((t) => t.assigneeId == member.userId).toList();
      final doneCount = assigned.where((t) => t.isDone).length;
      memberProgress.add(
        MemberProgressItem(
          user: user,
          isOwner: member.isOwner,
          totalTasks: assigned.length,
          completedTasks: doneCount,
        ),
      );
    }

    return GroupProgressSummary(
      groupId: groupId,
      totalTasks: groupTasks.length,
      completedTasks: groupTasks.where((t) => t.isDone).length,
      inProgressTasks:
          groupTasks.where((t) => t.status == TaskStatus.inProgress).length,
      todoTasks: groupTasks.where((t) => t.status == TaskStatus.todo).length,
      memberProgress: memberProgress,
    );
  }
}

