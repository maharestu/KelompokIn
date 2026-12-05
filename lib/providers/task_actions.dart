import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../models/task_model.dart';
import 'group_provider.dart';
import 'task_provider.dart';

/// Menjalankan toggle status selesai tugas secara optimistik dan menyinkronkan
/// ringkasan jumlah tugas di `GroupProvider` tanpa request berantai.
Future<void> toggleTaskDoneOptimistically(
  BuildContext context,
  TaskModel task,
) async {
  final taskProvider = context.read<TaskProvider>();
  final groupProvider = context.read<GroupProvider>();
  final delta = task.isDone ? -1 : 1;

  groupProvider.adjustGroupCounts(task.groupId, completedTasksDelta: delta);
  final updated = await taskProvider.toggleTaskDone(task);
  if (updated == null) {
    groupProvider.adjustGroupCounts(task.groupId, completedTasksDelta: -delta);
    if (context.mounted && taskProvider.submitError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(taskProvider.submitError!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
}

