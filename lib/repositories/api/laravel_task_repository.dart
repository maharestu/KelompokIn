import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../contracts/task_repository.dart';

/// Implementasi `TaskRepository` terhubung ke Laravel REST API.
class LaravelTaskRepository implements TaskRepository {
  final ApiClient _client;

  LaravelTaskRepository(this._client);

  @override
  Future<List<TaskModel>> getAllMyTasks({
    String? groupId,
    TaskStatus? status,
    String? searchQuery,
  }) async {
    final params = <String, dynamic>{};
    if (groupId != null && groupId.isNotEmpty) {
      params['group_id'] = groupId;
    }
    if (status != null) {
      params['status'] = status.apiValue;
    }
    final query = searchQuery?.trim() ?? '';
    if (query.isNotEmpty) {
      params['search'] = query;
    }

    final json = await _client.get(
      ApiEndpoints.tasks,
      queryParameters: params.isEmpty ? null : params,
    );
    final items = json['data'] as List<dynamic>? ?? const [];
    return items
        .map((e) => TaskModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<TaskModel>> getTasksByGroup(String groupId) async {
    final json = await _client.get(ApiEndpoints.groupTasks(groupId));
    final items = json['data'] as List<dynamic>? ?? const [];
    return items
        .map((e) => TaskModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<TaskModel> getTaskById(String taskId) async {
    final json = await _client.get(ApiEndpoints.taskDetail(taskId));
    return TaskModel.fromJson(json);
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
    final json = await _client.post(
      ApiEndpoints.tasks,
      body: {
        'group_id': int.tryParse(groupId) ?? groupId,
        'title': title.trim(),
        'description': description?.trim().isEmpty ?? true
            ? null
            : description!.trim(),
        'assignee_id':
            assigneeId == null ? null : (int.tryParse(assigneeId) ?? assigneeId),
        'priority': priority.apiValue,
        'due_date': dueDate.toIso8601String(),
      },
    );
    return TaskModel.fromJson(json);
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
    final json = await _client.put(
      ApiEndpoints.taskDetail(taskId),
      body: {
        'title': title.trim(),
        'description': description?.trim().isEmpty ?? true
            ? null
            : description!.trim(),
        'assignee_id':
            assigneeId == null ? null : (int.tryParse(assigneeId) ?? assigneeId),
        'status': status.apiValue,
        'priority': priority.apiValue,
        'due_date': dueDate.toIso8601String(),
      },
    );
    return TaskModel.fromJson(json);
  }

  @override
  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required TaskStatus status,
  }) async {
    final json = await _client.patch(
      ApiEndpoints.updateTaskStatus(taskId),
      body: {'status': status.apiValue},
    );
    return TaskModel.fromJson(json);
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _client.delete(ApiEndpoints.taskDetail(taskId));
  }

  @override
  Future<GroupProgressSummary> getGroupProgress(String groupId) async {
    final json = await _client.get(ApiEndpoints.groupProgress(groupId));
    final rawMembers = json['member_progress'] as List<dynamic>? ?? const [];
    final members = rawMembers.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return MemberProgressItem(
        user: UserModel.fromJson(
          Map<String, dynamic>.from(map['user'] as Map),
        ),
        isOwner: (map['is_owner'] as bool?) ?? false,
        totalTasks: (map['total_tasks'] as num?)?.toInt() ?? 0,
        completedTasks: (map['completed_tasks'] as num?)?.toInt() ?? 0,
      );
    }).toList();

    return GroupProgressSummary(
      groupId: json['group_id']?.toString() ?? groupId,
      totalTasks: (json['total_tasks'] as num?)?.toInt() ?? 0,
      completedTasks: (json['completed_tasks'] as num?)?.toInt() ?? 0,
      inProgressTasks: (json['in_progress_tasks'] as num?)?.toInt() ?? 0,
      todoTasks: (json['todo_tasks'] as num?)?.toInt() ?? 0,
      memberProgress: members,
    );
  }
}

