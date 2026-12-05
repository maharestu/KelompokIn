import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompokin/core/errors/app_exception.dart';
import 'package:kelompokin/models/file_model.dart';
import 'package:kelompokin/models/group_member_model.dart';
import 'package:kelompokin/models/group_model.dart';
import 'package:kelompokin/models/task_model.dart';
import 'package:kelompokin/models/user_model.dart';
import 'package:kelompokin/providers/file_provider.dart';
import 'package:kelompokin/providers/group_provider.dart';
import 'package:kelompokin/providers/task_provider.dart';
import 'package:kelompokin/repositories/contracts/file_repository.dart';
import 'package:kelompokin/repositories/contracts/group_repository.dart';
import 'package:kelompokin/repositories/contracts/task_repository.dart';

class _SpyTaskRepository implements TaskRepository {
  int getAllMyTasksCalls = 0;
  int getTasksByGroupCalls = 0;
  int getGroupProgressCalls = 0;
  Completer<TaskModel>? statusCompleter;
  bool shouldFailStatusUpdate = false;

  final TaskModel initialTask = TaskModel(
    id: 't1',
    groupId: 'g1',
    assigneeId: 'u1',
    createdBy: 'u1',
    title: 'Setup UI',
    status: TaskStatus.todo,
    priority: TaskPriority.medium,
    dueDate: DateTime.utc(2026, 12, 10),
    groupName: 'Kelompok 1',
  );

  @override
  Future<List<TaskModel>> getAllMyTasks({
    String? groupId,
    TaskStatus? status,
    String? searchQuery,
  }) async {
    getAllMyTasksCalls++;
    return [initialTask];
  }

  @override
  Future<List<TaskModel>> getTasksByGroup(String groupId) async {
    getTasksByGroupCalls++;
    return [initialTask];
  }

  @override
  Future<TaskModel> getTaskById(String taskId) async => initialTask;

  @override
  Future<TaskModel> createTask({
    required String groupId,
    required String title,
    String? description,
    String? assigneeId,
    TaskPriority priority = TaskPriority.medium,
    required DateTime dueDate,
  }) async {
    return TaskModel(
      id: 't2',
      groupId: groupId,
      assigneeId: assigneeId,
      createdBy: 'u1',
      title: title,
      description: description,
      status: TaskStatus.todo,
      priority: priority,
      dueDate: dueDate,
    );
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
    return initialTask.copyWith(
      title: title,
      description: description,
      assigneeId: assigneeId,
      status: status,
      priority: priority,
      dueDate: dueDate,
    );
  }

  @override
  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required TaskStatus status,
  }) async {
    if (statusCompleter != null) {
      return statusCompleter!.future;
    }
    if (shouldFailStatusUpdate) {
      throw const NetworkException('Timeout server');
    }
    return initialTask.copyWith(status: status);
  }

  @override
  Future<void> deleteTask(String taskId) async {}

  @override
  Future<GroupProgressSummary> getGroupProgress(String groupId) async {
    getGroupProgressCalls++;
    return const GroupProgressSummary(
      groupId: 'g1',
      totalTasks: 1,
      completedTasks: 0,
      inProgressTasks: 0,
      todoTasks: 1,
      memberProgress: [
        MemberProgressItem(
          user: UserModel(id: 'u1', fullName: 'Budi', email: 'budi@email.com'),
          isOwner: true,
          totalTasks: 1,
          completedTasks: 0,
        ),
      ],
    );
  }
}

class _SpyGroupRepository implements GroupRepository {
  int getMyGroupsCalls = 0;
  int getGroupDetailCalls = 0;
  int getGroupMembersCalls = 0;

  final _group = const GroupModel(
    id: 'g1',
    name: 'Kelompok 1',
    ownerId: 'u1',
    membersCount: 1,
    tasksCount: 1,
    completedTasksCount: 0,
  );

  @override
  Future<List<GroupModel>> getMyGroups({String? searchQuery}) async {
    getMyGroupsCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return [_group];
  }

  @override
  Future<GroupModel> getGroupById(String groupId) async {
    getGroupDetailCalls++;
    return _group;
  }

  @override
  Future<GroupModel> createGroup({
    required String name,
    String? description,
  }) async {
    return GroupModel(
      id: 'g2',
      name: name,
      description: description,
      ownerId: 'u1',
      membersCount: 1,
    );
  }

  @override
  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    String? description,
  }) async {
    return _group.copyWith(name: name, description: description);
  }

  @override
  Future<void> deleteGroup(String groupId) async {}

  @override
  Future<List<GroupMemberModel>> getGroupMembers(String groupId) async {
    getGroupMembersCalls++;
    return const [
      GroupMemberModel(
        id: 'gm1',
        groupId: 'g1',
        userId: 'u1',
        role: GroupRole.owner,
        user: UserModel(id: 'u1', fullName: 'Budi', email: 'budi@email.com'),
      ),
    ];
  }

  @override
  Future<GroupMemberModel> addMember({
    required String groupId,
    required String email,
    GroupRole role = GroupRole.member,
  }) async {
    return GroupMemberModel(
      id: 'gm2',
      groupId: groupId,
      userId: 'u2',
      role: role,
      user: UserModel(id: 'u2', fullName: 'Andi', email: email),
    );
  }

  @override
  Future<void> removeMember({
    required String groupId,
    required String memberId,
  }) async {}

  @override
  Future<List<UserModel>> searchAvailableUsers({
    required String groupId,
    String query = '',
  }) async =>
      const [];
}

class _SpyFileRepository implements FileRepository {
  int getFilesCalls = 0;

  @override
  Future<List<FileModel>> getFiles({
    String? groupId,
    String? taskId,
    String? searchQuery,
  }) async {
    getFilesCalls++;
    return const [];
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
    return FileModel(
      id: 'f1',
      groupId: groupId,
      uploadedBy: 'u1',
      taskId: taskId,
      fileName: fileName,
      filePath: 'groups/$groupId/$fileName',
      mimeType: mimeType,
      fileSizeBytes: fileSizeBytes,
    );
  }

  @override
  Future<String> downloadFile(String fileId) async => 'https://example.com/f1';

  @override
  Future<void> deleteFile(String fileId) async {}
}

void main() {
  test('TaskProvider toggles status optimistically and rolls back on error',
      () async {
    final repo = _SpyTaskRepository();
    final provider = TaskProvider(repo);

    await provider.loadAllTasks();
    await provider.loadGroupTasksAndProgress('g1');
    final initialCalls = repo.getAllMyTasksCalls;

    // 1. Optimistic update happens immediately before server future completes
    final completer = Completer<TaskModel>();
    repo.statusCompleter = completer;

    final pendingFuture = provider.toggleTaskDone(provider.allTasks.first);

    expect(provider.allTasks.first.isDone, isTrue);
    expect(provider.groupTasks.first.isDone, isTrue);
    expect(provider.progressState.data?.completedTasks, 1);

    // Complete server request
    completer.complete(repo.initialTask.copyWith(status: TaskStatus.done));
    final updated = await pendingFuture;
    expect(updated?.isDone, isTrue);
    // No redundant list refetches triggered
    expect(repo.getAllMyTasksCalls, initialCalls);
    expect(repo.getTasksByGroupCalls, 1);

    // 2. Rollback on error
    final failCompleter = Completer<TaskModel>();
    repo.statusCompleter = failCompleter;
    final rollbackFuture = provider.toggleTaskDone(provider.allTasks.first);
    expect(provider.allTasks.first.isDone, isFalse);

    failCompleter.completeError(const NetworkException('Server unreachable'));
    final failedResult = await rollbackFuture;
    expect(failedResult, isNull);
    expect(provider.allTasks.first.isDone, isTrue);
    expect(provider.progressState.data?.completedTasks, 1);
    expect(provider.submitError, 'Server unreachable');
  });

  test('TaskProvider mutations update local state without extra GET calls',
      () async {
    final repo = _SpyTaskRepository();
    final provider = TaskProvider(repo);

    await provider.loadAllTasks();
    await provider.loadGroupTasksAndProgress('g1');

    final created = await provider.createTask(
      groupId: 'g1',
      title: 'Tugas Baru',
      dueDate: DateTime.utc(2026, 12, 12),
    );
    expect(created, isNotNull);
    expect(provider.allTasks.length, 2);
    expect(provider.groupTasks.length, 2);
    expect(provider.progressState.data?.totalTasks, 2);
    expect(repo.getAllMyTasksCalls, 1);
    expect(repo.getTasksByGroupCalls, 1);

    final deleted = await provider.deleteTask(created!);
    expect(deleted, isTrue);
    expect(provider.allTasks.length, 1);
    expect(provider.groupTasks.length, 1);
    expect(provider.progressState.data?.totalTasks, 1);
    expect(repo.getAllMyTasksCalls, 1);
  });

  test('GroupProvider deduplicates concurrent loads and updates locally',
      () async {
    final repo = _SpyGroupRepository();
    final provider = GroupProvider(repo);

    // Concurrent calls share one request
    await Future.wait([
      provider.loadGroups(),
      provider.loadGroups(),
      provider.loadGroups(),
    ]);
    expect(repo.getMyGroupsCalls, 1);

    await provider.loadGroupDetail('g1');
    expect(repo.getGroupMembersCalls, 1);

    final added = await provider.addMember(groupId: 'g1', email: 'andi@email.com');
    expect(added, isTrue);
    expect(provider.activeMembers.length, 2);
    expect(provider.activeGroup?.membersCount, 2);
    expect(repo.getMyGroupsCalls, 1);
    expect(repo.getGroupMembersCalls, 1);

    provider.adjustGroupCounts('g1', completedTasksDelta: 1);
    expect(provider.activeGroup?.completedTasksCount, 1);
    expect(provider.groups.first.completedTasksCount, 1);
  });

  test('FileProvider upload and delete update local lists without extra GET',
      () async {
    final repo = _SpyFileRepository();
    final provider = FileProvider(repo);

    await provider.loadAllFiles();
    await provider.loadGroupFiles('g1');
    expect(repo.getFilesCalls, 2);

    final uploaded = await provider.uploadFile(
      groupId: 'g1',
      fileName: 'Laporan.pdf',
      mimeType: 'application/pdf',
      fileSizeBytes: 1024,
    );
    expect(uploaded, isNotNull);
    expect(provider.allFiles.length, 1);
    expect(provider.groupFiles.length, 1);
    expect(repo.getFilesCalls, 2);

    final deleted = await provider.deleteFile(uploaded!);
    expect(deleted, isTrue);
    expect(provider.allFiles, isEmpty);
    expect(provider.groupFiles, isEmpty);
    expect(repo.getFilesCalls, 2);
  });
}

