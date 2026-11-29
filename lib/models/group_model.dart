/// Entitas `groups` sesuai ERD dan konvensi JSON `snake_case` Laravel.
class GroupModel {
  final String id;
  final String name;
  final String? description;
  final String ownerId;
  final String? avatarUrl;
  final int membersCount;
  final int tasksCount;
  final int completedTasksCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const GroupModel({
    required this.id,
    required this.name,
    this.description,
    required this.ownerId,
    this.avatarUrl,
    this.membersCount = 0,
    this.tasksCount = 0,
    this.completedTasksCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  double get progressRatio {
    if (tasksCount <= 0) return 0;
    return (completedTasksCount / tasksCount).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressRatio * 100).round();

  bool isOwnedBy(String? userId) => userId != null && ownerId == userId;

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id: json['id'].toString(),
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      ownerId: json['owner_id'].toString(),
      avatarUrl: json['avatar_url'] as String?,
      membersCount: (json['members_count'] as num?)?.toInt() ?? 0,
      tasksCount: (json['tasks_count'] as num?)?.toInt() ?? 0,
      completedTasksCount:
          (json['completed_tasks_count'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'owner_id': ownerId,
      'avatar_url': avatarUrl,
      'members_count': membersCount,
      'tasks_count': tasksCount,
      'completed_tasks_count': completedTasksCount,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  GroupModel copyWith({
    String? id,
    String? name,
    String? description,
    String? ownerId,
    String? avatarUrl,
    int? membersCount,
    int? tasksCount,
    int? completedTasksCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      ownerId: ownerId ?? this.ownerId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      membersCount: membersCount ?? this.membersCount,
      tasksCount: tasksCount ?? this.tasksCount,
      completedTasksCount: completedTasksCount ?? this.completedTasksCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

