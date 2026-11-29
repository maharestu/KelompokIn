import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../models/file_model.dart';
import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/file_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_button.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/file_card.dart';
import '../../widgets/member_tile.dart';
import '../../widgets/progress_bar_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/task_card.dart';
import '../../widgets/user_avatar.dart';
import '../file/upload_file_sheet.dart';
import 'manage_members_sheet.dart';

/// Detail Kelompok sesuai desain Figma (`3:7507`, `3:7790`, `3:7734`) dengan
/// 3 Tab terintegrasi (Tugas, Anggota, File), ringkasan progres, dan kontrol peran Pemilik Kelompok.
class GroupDetailScreen extends StatefulWidget {
  final String groupId;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    final groupProvider = context.read<GroupProvider>();
    final taskProvider = context.read<TaskProvider>();
    final fileProvider = context.read<FileProvider>();

    await Future.wait([
      groupProvider.loadGroupDetail(widget.groupId, silent: silent),
      taskProvider.loadGroupTasksAndProgress(widget.groupId, silent: silent),
      fileProvider.loadGroupFiles(widget.groupId, silent: silent),
    ]);
  }

  Future<void> _handleDeleteGroup(GroupModel group) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Kelompok',
      message:
          'Yakin ingin menghapus kelompok "${group.name}"? Semua tugas dan file di dalamnya akan ikut terhapus.',
      confirmLabel: 'Hapus Kelompok',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final groupProvider = context.read<GroupProvider>();
    final ok = await groupProvider.deleteGroup(group.id);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kelompok berhasil dihapus.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go(AppRoutes.home);
    } else if (groupProvider.submitError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(groupProvider.submitError!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _handleRemoveMember(GroupMemberModel member) async {
    final name = member.user?.fullName ?? 'anggota ini';
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Keluarkan Anggota',
      message: 'Keluarkan $name dari kelompok?',
      confirmLabel: 'Keluarkan',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final groupProvider = context.read<GroupProvider>();
    final ok = await groupProvider.removeMember(
      groupId: widget.groupId,
      memberId: member.id,
    );
    if (!mounted) return;

    if (ok) {
      await context
          .read<TaskProvider>()
          .loadGroupTasksAndProgress(widget.groupId, silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name telah dikeluarkan dari kelompok.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (groupProvider.submitError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(groupProvider.submitError!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _handleDeleteFile(FileModel file) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus File',
      message: 'Hapus "${file.fileName}" dari repositori kelompok?',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final fileProvider = context.read<FileProvider>();
    final ok = await fileProvider.deleteFile(file);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'File "${file.fileName}" berhasil dihapus.'
              : (fileProvider.submitError ?? 'Gagal menghapus file.'),
        ),
        backgroundColor: ok ? AppColors.success : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().currentUser?.id;
    final groupProvider = context.watch<GroupProvider>();
    final detailState = groupProvider.detailState;
    final group = detailState.data;
    final isOwner = group?.isOwnedBy(currentUserId) ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(group?.name ?? 'Detail Kelompok'),
        actions: [
          if (group != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (value) {
                if (value == 'progress') {
                  context.push(AppRoutes.groupProgressPath(group.id));
                } else if (value == 'edit') {
                  context.push(AppRoutes.editGroupPath(group.id));
                } else if (value == 'delete') {
                  _handleDeleteGroup(group);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'progress',
                  child: Row(
                    children: [
                      Icon(Icons.bar_chart_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Lihat Progres Tim'),
                    ],
                  ),
                ),
                if (isOwner) ...[
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 10),
                        Text('Edit Kelompok'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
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
                          'Hapus Kelompok',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (detailState.isLoading && group == null) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.pagePadding),
              child: LoadingStateView(itemCount: 3),
            );
          }

          if (detailState.isError && group == null) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.pagePadding),
              child: ErrorStateView(
                message:
                    detailState.errorMessage ?? 'Gagal memuat detail kelompok.',
                onRetry: () => _loadAll(),
              ),
            );
          }

          if (group == null) return const SizedBox.shrink();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  AppSpacing.sm,
                  AppSpacing.pagePadding,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          name: group.name,
                          seedId: group.id,
                          size: 66,
                          isSquare: false,
                          iconOverride: Icons.groups_rounded,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${group.membersCount} anggota · ${group.tasksCount} tugas',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (group.description != null &&
                                  group.description!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  group.description!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () =>
                          context.push(AppRoutes.groupProgressPath(group.id)),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      child: ProgressBarCard(
                        title: 'Progres Kelompok',
                        subtitle:
                            '${group.completedTasksCount} dari ${group.tasksCount} tugas selesai · Ketuk untuk detail',
                        progressRatio: group.progressRatio,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.primaryLight, width: 2),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 2.5,
                  dividerColor: Colors.transparent,
                  labelStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: const [
                    Tab(text: 'Tugas'),
                    Tab(text: 'Anggota'),
                    Tab(text: 'File'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _GroupTasksTab(
                      groupId: group.id,
                      onRefresh: () => _loadAll(silent: true),
                    ),
                    _GroupMembersTab(
                      groupId: group.id,
                      isOwner: isOwner,
                      onRemoveMember: _handleRemoveMember,
                      onRefresh: () => _loadAll(silent: true),
                    ),
                    _GroupFilesTab(
                      groupId: group.id,
                      isOwner: isOwner,
                      currentUserId: currentUserId,
                      onDeleteFile: _handleDeleteFile,
                      onRefresh: () => _loadAll(silent: true),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GroupTasksTab extends StatelessWidget {
  final String groupId;
  final Future<void> Function() onRefresh;

  const _GroupTasksTab({
    required this.groupId,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final groupProvider = context.watch<GroupProvider>();
    final state = taskProvider.groupTasksState;
    final tasks = taskProvider.groupTasks;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daftar Tugas',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              AppButton(
                label: '+ Tambah',
                isCompact: true,
                expand: false,
                onPressed: () =>
                    context.push(AppRoutes.createGroupTaskPath(groupId)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading && !state.hasData)
            const LoadingStateView(itemCount: 3)
          else if (state.isError && !state.hasData)
            ErrorStateView(
              message: state.errorMessage ?? 'Gagal memuat tugas.',
              onRetry: onRefresh,
            )
          else if (tasks.isEmpty)
            EmptyStateView(
              icon: Icons.assignment_outlined,
              title: 'Belum Ada Tugas',
              description:
                  'Tambahkan tugas pertama untuk kelompok ini agar progres tim bisa dipantau.',
              actionLabel: '+ Tambah Tugas',
              onAction: () =>
                  context.push(AppRoutes.createGroupTaskPath(groupId)),
            )
          else
            ...tasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TaskCard(
                  task: task,
                  onTap: () => context.push(AppRoutes.taskDetailPath(task.id)),
                  onToggleDone: () async {
                    await taskProvider.toggleTaskDone(task);
                    if (context.mounted) {
                      await Future.wait([
                        groupProvider.loadGroupDetail(groupId, silent: true),
                        groupProvider.loadGroups(silent: true),
                      ]);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupMembersTab extends StatelessWidget {
  final String groupId;
  final bool isOwner;
  final Future<void> Function(GroupMemberModel member) onRemoveMember;
  final Future<void> Function() onRefresh;

  const _GroupMembersTab({
    required this.groupId,
    required this.isOwner,
    required this.onRemoveMember,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final groupProvider = context.watch<GroupProvider>();
    final state = groupProvider.membersState;
    final members = groupProvider.activeMembers;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daftar Anggota',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (isOwner)
                AppButton(
                  label: '+ Tambah',
                  isCompact: true,
                  expand: false,
                  onPressed: () =>
                      ManageMembersSheet.show(context, groupId: groupId),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading && !state.hasData)
            const LoadingStateView(itemCount: 3)
          else if (state.isError && !state.hasData)
            ErrorStateView(
              message: state.errorMessage ?? 'Gagal memuat anggota.',
              onRetry: onRefresh,
            )
          else if (members.isEmpty)
            const EmptyStateView(
              icon: Icons.people_outline_rounded,
              title: 'Belum Ada Anggota',
              description: 'Kelompok ini belum memiliki anggota terdaftar.',
            )
          else
            ...members.map(
              (member) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MemberTile(
                  member: member,
                  canRemove: isOwner,
                  onRemove: () => onRemoveMember(member),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupFilesTab extends StatelessWidget {
  final String groupId;
  final bool isOwner;
  final String? currentUserId;
  final Future<void> Function(FileModel file) onDeleteFile;
  final Future<void> Function() onRefresh;

  const _GroupFilesTab({
    required this.groupId,
    required this.isOwner,
    required this.currentUserId,
    required this.onDeleteFile,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final fileProvider = context.watch<FileProvider>();
    final state = fileProvider.groupFilesState;
    final files = fileProvider.groupFiles;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'File Tersimpan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              AppButton(
                label: '+ Upload',
                isCompact: true,
                expand: false,
                onPressed: () =>
                    UploadFileSheet.show(context, initialGroupId: groupId),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading && !state.hasData)
            const LoadingStateView(itemCount: 2)
          else if (state.isError && !state.hasData)
            ErrorStateView(
              message: state.errorMessage ?? 'Gagal memuat file kelompok.',
              onRetry: onRefresh,
            )
          else if (files.isEmpty)
            EmptyStateView(
              icon: Icons.folder_open_rounded,
              title: 'Belum Ada File',
              description:
                  'Unggah dokumen, desain, atau arsip proyek untuk dibagikan ke seluruh anggota.',
              actionLabel: '+ Upload File',
              onAction: () =>
                  UploadFileSheet.show(context, initialGroupId: groupId),
            )
          else
            ...files.map(
              (file) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FileCard(
                  file: file,
                  showGroupName: false,
                  canDelete: isOwner || file.uploadedBy == currentUserId,
                  onDownload: () async {
                    final url = await fileProvider.downloadFile(file.id);
                    if (!context.mounted) return;
                    if (url != null) {
                      final uri = Uri.tryParse(url);
                      if (uri != null) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Mengunduh ${file.fileName}...'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      }
                    }
                  },
                  onDelete: () => onDeleteFile(file),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

