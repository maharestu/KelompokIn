import '../../models/task_model.dart';
import '../../models/user_model.dart';

/// Ringkasan kalkulasi progres per individu dalam sebuah kelompok.
class MemberProgressItem {
  final UserModel user;
  final bool isOwner;
  final int totalTasks;
  final int completedTasks;

  const MemberProgressItem({
    required this.user,
    required this.isOwner,
    required this.totalTasks,
    required this.completedTasks,
  });

  double get progressRatio {
    if (totalTasks <= 0) return 0;
    return (completedTasks / totalTasks).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressRatio * 100).round();
}

/// Ringkasan kalkulasi progres keseluruhan kelompok dan tiap anggotanya.
class GroupProgressSummary {
  final String groupId;
  final int totalTasks;
  final int completedTasks;
  final int inProgressTasks;
  final int todoTasks;
  final List<MemberProgressItem> memberProgress;

  const GroupProgressSummary({
    required this.groupId,
    required this.totalTasks,
    required this.completedTasks,
    required this.inProgressTasks,
    required this.todoTasks,
    required this.memberProgress,
  });

  double get progressRatio {
    if (totalTasks <= 0) return 0;
    return (completedTasks / totalTasks).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressRatio * 100).round();
}

/// Kontrak abstrak manajemen tugas dan kalkulasi progres (`tasks`).
abstract interface class TaskRepository {
  Future<List<TaskModel>> getAllMyTasks({
    String? groupId,
    TaskStatus? status,
    String? searchQuery,
  });

  Future<List<TaskModel>> getTasksByGroup(String groupId);

  Future<TaskModel> getTaskById(String taskId);

  Future<TaskModel> createTask({
    required String groupId,
    required String title,
    String? description,
    String? assigneeId,
    TaskPriority priority = TaskPriority.medium,
    required DateTime dueDate,
  });

  Future<TaskModel> updateTask({
    required String taskId,
    required String title,
    String? description,
    String? assigneeId,
    required TaskStatus status,
    required TaskPriority priority,
    required DateTime dueDate,
  });

  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required TaskStatus status,
  });

  Future<void> deleteTask(String taskId);

  Future<GroupProgressSummary> getGroupProgress(String groupId);
}

