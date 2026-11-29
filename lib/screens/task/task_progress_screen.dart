import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/progress_bar_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';

/// Layar Progress Tugas sesuai desain Figma (`3:7670`):
/// menampilkan kalkulasi progres keseluruhan kelompok dan progres per anggota.
class TaskProgressScreen extends StatefulWidget {
  final String groupId;

  const TaskProgressScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<TaskProgressScreen> createState() => _TaskProgressScreenState();
}

class _TaskProgressScreenState extends State<TaskProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final groupProvider = context.read<GroupProvider>();
    final taskProvider = context.read<TaskProvider>();
    await Future.wait([
      if (groupProvider.activeGroup?.id != widget.groupId)
        groupProvider.loadGroupDetail(widget.groupId, silent: true),
      taskProvider.loadGroupTasksAndProgress(widget.groupId),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final group = context.watch<GroupProvider>().activeGroup;
    final taskProvider = context.watch<TaskProvider>();
    final state = taskProvider.progressState;
    final summary = state.data;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Progress Tim'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pagePadding,
            AppSpacing.md,
            AppSpacing.pagePadding,
            AppSpacing.xxxl,
          ),
          children: [
            if (group != null) ...[
              Text(
                group.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (state.isLoading && summary == null)
              const LoadingStateView(itemCount: 3)
            else if (state.isError && summary == null)
              ErrorStateView(
                message: state.errorMessage ?? 'Gagal memuat progres tim.',
                onRetry: _load,
              )
            else if (summary != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip(
                    label: '${summary.completedTasks} Selesai',
                    backgroundColor: AppColors.successLight,
                    foregroundColor: AppColors.success,
                  ),
                  StatusChip(
                    label: '${summary.inProgressTasks} Dikerjakan',
                    backgroundColor: AppColors.infoLight,
                    foregroundColor: AppColors.info,
                  ),
                  StatusChip(
                    label: '${summary.todoTasks} Belum',
                    backgroundColor: AppColors.surfaceSubtle,
                    foregroundColor: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ProgressBarCard(
                title: 'Progres Keseluruhan',
                subtitle:
                    '${summary.completedTasks} dari ${summary.totalTasks} tugas kelompok selesai',
                progressRatio: summary.progressRatio,
              ),
              const SizedBox(height: 24),
              const Text(
                'Progres Per Anggota',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              if (summary.memberProgress.isEmpty)
                const EmptyStateView(
                  icon: Icons.people_outline_rounded,
                  title: 'Belum Ada Anggota',
                  description: 'Tambahkan anggota ke kelompok untuk memantau kontribusi.',
                )
              else
                ...summary.memberProgress.map((item) {
                  final isAllDone = item.totalTasks > 0 &&
                      item.completedTasks == item.totalTasks;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: item.user.fullName,
                            seedId: item.user.id,
                            size: 44,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.user.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      item.totalTasks == 0
                                          ? '0 tugas'
                                          : '${item.completedTasks}/${item.totalTasks} · ${item.progressPercent}%',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: item.progressRatio,
                                    minHeight: 7,
                                    backgroundColor: AppColors.primarySoft,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      isAllDone
                                          ? AppColors.success
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            isAllDone
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: isAllDone
                                ? AppColors.success
                                : AppColors.borderStrong,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),
              AppButton(
                label: 'Kembali ke Kelompok',
                variant: AppButtonVariant.outlined,
                onPressed: () => context.pop(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

