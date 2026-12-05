import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/task_model.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_button.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';

/// Detail Tugas sesuai desain Figma (`3:7623`) dengan kontrol status cepat,
/// edit/hapus tugas, dan akses langsung ke Progres Tim.
class TaskDetailScreen extends StatefulWidget {
  final String taskId;

  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TaskProvider>().loadTaskDetail(widget.taskId);
      }
    });
  }

  Future<void> _changeStatus(TaskModel task, TaskStatus newStatus) async {
    final taskProvider = context.read<TaskProvider>();
    final groupProvider = context.read<GroupProvider>();
    final completedDelta =
        (newStatus == TaskStatus.done ? 1 : 0) - (task.isDone ? 1 : 0);

    groupProvider.adjustGroupCounts(
      task.groupId,
      completedTasksDelta: completedDelta,
    );

    final updated = await taskProvider.updateTaskStatus(
      task: task,
      newStatus: newStatus,
    );
    if (!mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status diubah menjadi "${newStatus.label}".'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      groupProvider.adjustGroupCounts(
        task.groupId,
        completedTasksDelta: -completedDelta,
      );
      if (taskProvider.submitError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(taskProvider.submitError!),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _deleteTask(TaskModel task) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Tugas',
      message: 'Apakah kamu yakin ingin menghapus tugas "${task.title}"?',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final taskProvider = context.read<TaskProvider>();
    final groupProvider = context.read<GroupProvider>();
    final ok = await taskProvider.deleteTask(task);
    if (!mounted) return;

    if (ok) {
      groupProvider.adjustGroupCounts(
        task.groupId,
        tasksDelta: -1,
        completedTasksDelta: task.isDone ? -1 : 0,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tugas berhasil dihapus.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final state = taskProvider.detailState;
    final task = state.data;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Detail Tugas'),
        actions: [
          if (task != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (value) {
                if (value == 'edit') {
                  context.push(AppRoutes.editTaskPath(task.id));
                } else if (value == 'progress') {
                  context.push(AppRoutes.groupProgressPath(task.groupId));
                } else if (value == 'delete') {
                  _deleteTask(task);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit Tugas'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'progress',
                  child: Row(
                    children: [
                      Icon(Icons.bar_chart_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Lihat Progres Tim'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Hapus Tugas',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (state.isLoading && task == null) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.pagePadding),
              child: LoadingStateView(itemCount: 3),
            );
          }
          if (state.isError && task == null) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.pagePadding),
              child: ErrorStateView(
                message: state.errorMessage ?? 'Gagal memuat detail tugas.',
                onRetry: () => taskProvider.loadTaskDetail(widget.taskId),
              ),
            );
          }
          if (task == null) return const SizedBox.shrink();

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              AppSpacing.md,
              AppSpacing.pagePadding,
              AppSpacing.xxxl,
            ),
            children: [
              Text(
                task.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip.taskStatus(task.status),
                  StatusChip.priority(task.priority),
                  if (task.groupName != null)
                    StatusChip(
                      label: task.groupName!,
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primary,
                      icon: Icons.groups_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Deskripsi',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      task.description != null && task.description!.isNotEmpty
                          ? task.description!
                          : 'Belum ada deskripsi untuk tugas ini.',
                      style: TextStyle(
                        fontSize: 14,
                        color: task.description != null &&
                                task.description!.isNotEmpty
                            ? AppColors.textSecondary
                            : AppColors.textHint,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Penanggung Jawab',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (task.assignee != null)
                      Row(
                        children: [
                          UserAvatar(
                            name: task.assignee!.fullName,
                            seedId: task.assignee!.id,
                            size: 40,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.assignee!.fullName,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  task.assignee!.email,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      const Text(
                        'Belum ada anggota yang ditugaskan.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(),
                    ),
                    const Text(
                      'Deadline',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: task.isOverdue
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          DateFormatter.formatFullDate(task.dueDate),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '(${DateFormatter.relativeDeadlineLabel(task.dueDate, isDone: task.isDone)})',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: task.isOverdue
                                ? AppColors.danger
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Perbarui Status',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TaskStatus.values.map((status) {
                  final selected = task.status == status;
                  return ChoiceChip(
                    label: Text(status.label),
                    selected: selected,
                    selectedColor: AppColors.primaryLight,
                    onSelected: selected
                        ? null
                        : (_) => _changeStatus(task, status),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: task.isDone
                    ? 'Tandai Belum Selesai'
                    : 'Tandai Tugas Selesai',
                variant: task.isDone
                    ? AppButtonVariant.outlined
                    : AppButtonVariant.primary,
                icon: task.isDone
                    ? Icons.replay_rounded
                    : Icons.check_circle_outline_rounded,
                onPressed: () => _changeStatus(
                  task,
                  task.isDone ? TaskStatus.todo : TaskStatus.done,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

