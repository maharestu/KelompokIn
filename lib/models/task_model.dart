import 'user_model.dart';

enum TaskStatus {
  todo('todo', 'Belum Dikerjakan'),
  inProgress('in_progress', 'Sedang Dikerjakan'),
  done('done', 'Selesai');

  final String apiValue;
  final String label;

  const TaskStatus(this.apiValue, this.label);

  static TaskStatus fromApi(String? value) {
    return TaskStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => TaskStatus.todo,
    );
  }
}

enum TaskPriority {
  low('low', 'Rendah'),
  medium('medium', 'Sedang'),
  high('high', 'Tinggi');

  final String apiValue;
  final String label;

  const TaskPriority(this.apiValue, this.label);

  static TaskPriority fromApi(String? value) {
    return TaskPriority.values.firstWhere(
      (p) => p.apiValue == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// Entitas `tasks` sesuai ERD dan konvensi JSON `snake_case` Laravel.
class TaskModel {
  final String id;
  final String groupId;
  final String? assigneeId;
  final String createdBy;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime dueDate;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserModel? assignee;
  final String? groupName;

  const TaskModel({
    required this.id,
    required this.groupId,
    this.assigneeId,
    required this.createdBy,
    required this.title,
    this.description,
    required this.status,
    this.priority = TaskPriority.medium,
    required this.dueDate,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
    this.assignee,
    this.groupName,
  });

  bool get isDone => status == TaskStatus.done;

  bool get isOverdue {
    if (isDone) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return target.isBefore(today);
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'].toString(),
      groupId: json['group_id'].toString(),
      assigneeId: json['assignee_id']?.toString(),
      createdBy: json['created_by'].toString(),
      title: (json['title'] as String?) ?? '',
      description: json['description'] as String?,
      status: TaskStatus.fromApi(json['status'] as String?),
      priority: TaskPriority.fromApi(json['priority'] as String?),
      dueDate: DateTime.parse(json['due_date'].toString()),
      completedAt: _parseDate(json['completed_at']),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      assignee: json['assignee'] is Map<String, dynamic>
          ? UserModel.fromJson(json['assignee'] as Map<String, dynamic>)
          : null,
      groupName: json['group_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'group_id': groupId,
      'assignee_id': assigneeId,
      'created_by': createdBy,
      'title': title,
      'description': description,
      'status': status.apiValue,
      'priority': priority.apiValue,
      'due_date': dueDate.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      if (assignee != null) 'assignee': assignee!.toJson(),
      if (groupName != null) 'group_name': groupName,
    };
  }

  TaskModel copyWith({
    String? id,
    String? groupId,
    String? assigneeId,
    bool clearAssignee = false,
    String? createdBy,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    UserModel? assignee,
    bool clearAssigneeModel = false,
    String? groupName,
  }) {
    return TaskModel(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
      createdBy: createdBy ?? this.createdBy,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignee: clearAssigneeModel ? null : (assignee ?? this.assignee),
      groupName: groupName ?? this.groupName,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

