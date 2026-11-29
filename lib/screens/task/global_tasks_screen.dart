import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/state_views.dart';
import '../../widgets/task_card.dart';

/// Tab `Tugas` di Bottom Navigation: menampilkan seluruh tugas lintas kelompok,
/// filter status, filter tugas saya, pencarian, dan shortcut ke Kalender Deadline.
class GlobalTasksScreen extends StatefulWidget {
  const GlobalTasksScreen({super.key});

  @override
  State<GlobalTasksScreen> createState() => _GlobalTasksScreenState();
}

class _GlobalTasksScreenState extends State<GlobalTasksScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    final taskProvider = context.read<TaskProvider>();
    final groupProvider = context.read<GroupProvider>();
    await Future.wait([
      taskProvider.loadAllTasks(silent: silent),
      if (groupProvider.groups.isEmpty) groupProvider.loadGroups(silent: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().currentUser?.id;
    final taskProvider = context.watch<TaskProvider>();
    final groupProvider = context.watch<GroupProvider>();
    final state = taskProvider.allTasksState;

    final query = taskProvider.searchQuery.trim().toLowerCase();
    final filtered = taskProvider.allTasks.where((task) {
      if (taskProvider.onlyMyTasks && task.assigneeId != userId) {
        return false;
      }
      if (taskProvider.statusFilter != null &&
          task.status != taskProvider.statusFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = task.title.toLowerCase().contains(query);
        final inGroup =
            task.groupName?.toLowerCase().contains(query) ?? false;
        if (!inTitle && !inGroup) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tugas'),
        actions: [
          IconButton(
            tooltip: 'Kalender Deadline',
            onPressed: () => context.push(AppRoutes.calendar),
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          if (groupProvider.groups.isNotEmpty)
            IconButton(
              tooltip: 'Tambah Tugas',
              onPressed: () => context.push(AppRoutes.createTaskGlobal),
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              AppSpacing.sm,
              AppSpacing.pagePadding,
              AppSpacing.sm,
            ),
            child: AppSearchBar(
              controller: _searchController,
              hintText: 'Cari tugas atau nama kelompok...',
              onChanged: (value) =>
                  taskProvider.setFilters(searchQuery: value),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pagePadding,
              ),
              children: [
                FilterChip(
                  label: const Text('Tugas Saya'),
                  selected: taskProvider.onlyMyTasks,
                  selectedColor: AppColors.primaryLight,
                  checkmarkColor: AppColors.primaryDark,
                  onSelected: (selected) =>
                      taskProvider.setFilters(onlyMyTasks: selected),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: taskProvider.statusFilter == null,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (_) =>
                      taskProvider.setFilters(clearStatus: true),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Belum'),
                  selected: taskProvider.statusFilter == TaskStatus.todo,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (_) =>
                      taskProvider.setFilters(status: TaskStatus.todo),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Dikerjakan'),
                  selected: taskProvider.statusFilter == TaskStatus.inProgress,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (_) =>
                      taskProvider.setFilters(status: TaskStatus.inProgress),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Selesai'),
                  selected: taskProvider.statusFilter == TaskStatus.done,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (_) =>
                      taskProvider.setFilters(status: TaskStatus.done),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadData(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  AppSpacing.sm,
                  AppSpacing.pagePadding,
                  AppSpacing.xxxl,
                ),
                children: [
                  if (state.isLoading && !state.hasData)
                    const LoadingStateView(itemCount: 4)
                  else if (state.isError && !state.hasData)
                    ErrorStateView(
                      message: state.errorMessage ?? 'Gagal memuat tugas.',
                      onRetry: () => _loadData(),
                    )
                  else if (filtered.isEmpty)
                    EmptyStateView(
                      icon: Icons.task_alt_rounded,
                      title: 'Tidak Ada Tugas',
                      description: taskProvider.allTasks.isEmpty
                          ? 'Belum ada tugas di seluruh kelompokmu.'
                          : 'Tidak ada tugas yang sesuai dengan filter saat ini.',
                      actionLabel: groupProvider.groups.isNotEmpty
                          ? '+ Tambah Tugas'
                          : null,
                      onAction: groupProvider.groups.isNotEmpty
                          ? () => context.push(AppRoutes.createTaskGlobal)
                          : null,
                    )
                  else
                    ...filtered.map(
                      (task) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TaskCard(
                          task: task,
                          showGroupName: true,
                          onTap: () =>
                              context.push(AppRoutes.taskDetailPath(task.id)),
                          onToggleDone: () async {
                            await taskProvider.toggleTaskDone(task);
                            if (context.mounted) {
                              await groupProvider.loadGroups(silent: true);
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: groupProvider.groups.isNotEmpty
          ? FloatingActionButton.extended(
              heroTag: 'fab_global_tasks',
              onPressed: () => context.push(AppRoutes.createTaskGlobal),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tugas'),
            )
          : null,
    );
  }
}

