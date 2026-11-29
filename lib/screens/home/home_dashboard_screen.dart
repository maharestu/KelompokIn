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
import '../../widgets/app_button.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/group_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/task_card.dart';
import '../../widgets/user_avatar.dart';

/// Halaman Beranda (Dashboard) sesuai desain Figma (`3:7459`) tanpa ikon notifikasi,
/// dilengkapi shortcut Kalender Deadline, pencarian kelompok/tugas, dan ringkasan progres.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final _searchController = TextEditingController();
  String _localQuery = '';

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
    final groupProvider = context.read<GroupProvider>();
    final taskProvider = context.read<TaskProvider>();
    await Future.wait([
      groupProvider.loadGroups(silent: silent),
      taskProvider.loadAllTasks(silent: silent),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final groupProvider = context.watch<GroupProvider>();
    final taskProvider = context.watch<TaskProvider>();

    final groupsState = groupProvider.groupsState;
    final allGroups = groupProvider.groups;
    final allTasks = taskProvider.allTasks;

    final query = _localQuery.trim().toLowerCase();
    final filteredGroups = query.isEmpty
        ? allGroups
        : allGroups
            .where(
              (g) =>
                  g.name.toLowerCase().contains(query) ||
                  (g.description?.toLowerCase().contains(query) ?? false),
            )
            .toList();

    final filteredTasks = query.isEmpty
        ? const <TaskModel>[]
        : allTasks
            .where(
              (t) =>
                  t.title.toLowerCase().contains(query) ||
                  (t.groupName?.toLowerCase().contains(query) ?? false),
            )
            .toList();

    final activeTaskCount = allTasks.where((t) => !t.isDone).length;
    final doneTaskCount = allTasks.where((t) => t.isDone).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadData(silent: false),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              AppSpacing.lg,
              AppSpacing.pagePadding,
              AppSpacing.xxxl,
            ),
            children: [
              // Header Beranda (tanpa bell notifikasi, diganti kalender & avatar)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'KelompokIn',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        if (user != null)
                          Text(
                            'Halo, ${user.fullName}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Kalender Deadline',
                    onPressed: () => context.push(AppRoutes.calendar),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.calendar_month_rounded, size: 22),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => context.go(AppRoutes.account),
                    child: UserAvatar(
                      name: user?.fullName ?? 'U',
                      seedId: user?.id,
                      size: 40,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Search Bar (Cari kelompok atau tugas)
              AppSearchBar(
                controller: _searchController,
                hintText: 'Cari kelompok atau tugas...',
                onChanged: (value) {
                  setState(() => _localQuery = value);
                },
              ),
              const SizedBox(height: 20),

              // Kartu Ringkasan Cepat (hanya tampil saat tidak sedang mencari)
              if (query.isEmpty) ...[
                _SummaryStrip(
                  groupCount: allGroups.length,
                  activeTaskCount: activeTaskCount,
                  doneTaskCount: doneTaskCount,
                  onTapCalendar: () => context.push(AppRoutes.calendar),
                ),
                const SizedBox(height: 24),
              ],

              // Header Daftar Kelompok
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    query.isEmpty ? 'Kelompok Saya' : 'Hasil Kelompok',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (allGroups.isNotEmpty && query.isEmpty)
                    TextButton(
                      onPressed: () => context.push(AppRoutes.allGroups),
                      child: const Text(
                        'Lihat Semua',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // 4 Kondisi UI untuk Daftar Kelompok
              if (groupsState.isLoading && !groupsState.hasData)
                const LoadingStateView(itemCount: 2, itemHeight: 98)
              else if (groupsState.isError && !groupsState.hasData)
                ErrorStateView(
                  message: groupsState.errorMessage ??
                      'Tidak dapat memuat data kelompok.',
                  onRetry: () => _loadData(),
                )
              else if (filteredGroups.isEmpty)
                EmptyStateView(
                  icon: query.isEmpty
                      ? Icons.group_add_outlined
                      : Icons.search_off_rounded,
                  title: query.isEmpty
                      ? 'Belum Ada Kelompok'
                      : 'Kelompok Tidak Ditemukan',
                  description: query.isEmpty
                      ? 'Buat kelompok baru untuk mulai membagi tugas dan mengelola file bersama tim.'
                      : 'Tidak ada kelompok yang cocok dengan "$_localQuery".',
                  actionLabel: query.isEmpty ? '+ Buat Kelompok Baru' : null,
                  onAction: query.isEmpty
                      ? () => context.push(AppRoutes.createGroup)
                      : null,
                )
              else
                Column(
                  children: (query.isEmpty
                          ? filteredGroups.take(3)
                          : filteredGroups)
                      .map(
                        (group) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GroupCard(
                            group: group,
                            isOwner: group.isOwnedBy(user?.id),
                            onTap: () => context.push(
                              AppRoutes.groupDetailPath(group.id),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),

              // Hasil Tugas saat user mengetik di search bar
              if (query.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Hasil Tugas',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredTasks.isEmpty)
                  EmptyStateView(
                    icon: Icons.assignment_outlined,
                    title: 'Tugas Tidak Ditemukan',
                    description:
                        'Tidak ada tugas yang cocok dengan "$_localQuery".',
                  )
                else
                  Column(
                    children: filteredTasks
                        .map(
                          (task) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: TaskCard(
                              task: task,
                              showGroupName: true,
                              onTap: () => context.push(
                                AppRoutes.taskDetailPath(task.id),
                              ),
                              onToggleDone: () async {
                                await taskProvider.toggleTaskDone(task);
                                if (mounted) {
                                  await groupProvider.loadGroups(silent: true);
                                }
                              },
                            ),
                          ),
                        )
                        .toList(),
                  ),
              ],

              const SizedBox(height: 20),
              AppButton(
                label: '+ Buat Kelompok Baru',
                onPressed: () => context.push(AppRoutes.createGroup),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  final int groupCount;
  final int activeTaskCount;
  final int doneTaskCount;
  final VoidCallback onTapCalendar;

  const _SummaryStrip({
    required this.groupCount,
    required this.activeTaskCount,
    required this.doneTaskCount,
    required this.onTapCalendar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              label: 'Kelompok',
              value: '$groupCount',
              color: AppColors.primary,
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: _StatItem(
              label: 'Tugas Aktif',
              value: '$activeTaskCount',
              color: AppColors.warning,
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: _StatItem(
              label: 'Selesai',
              value: '$doneTaskCount',
              color: AppColors.success,
            ),
          ),
          _verticalDivider(),
          InkWell(
            onTap: onTapCalendar,
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Column(
                children: [
                  Icon(
                    Icons.event_note_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Kalender',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 32,
      color: AppColors.divider,
      margin: const EdgeInsets.symmetric(horizontal: 6),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

