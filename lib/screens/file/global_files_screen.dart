import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../models/file_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/file_provider.dart';
import '../../providers/group_provider.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/file_card.dart';
import '../../widgets/state_views.dart';
import 'upload_file_sheet.dart';

/// Tab `File` di Bottom Navigation sesuai desain Figma (`3:7734`):
/// pencarian, filter per kelompok, unduh simulasi, hapus (permission-guarded), dan upload file.
class GlobalFilesScreen extends StatefulWidget {
  const GlobalFilesScreen({super.key});

  @override
  State<GlobalFilesScreen> createState() => _GlobalFilesScreenState();
}

class _GlobalFilesScreenState extends State<GlobalFilesScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false, bool force = false}) async {
    final fileProvider = context.read<FileProvider>();
    final groupProvider = context.read<GroupProvider>();
    await Future.wait([
      fileProvider.loadAllFiles(silent: silent, force: force),
      if (force || groupProvider.groupsState.isInitial)
        groupProvider.loadGroups(silent: true, force: force),
    ]);
  }

  Future<void> _handleDelete(FileModel file) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus File',
      message: 'Hapus "${file.fileName}" dari repositori?',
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
    final fileProvider = context.watch<FileProvider>();
    final groupProvider = context.watch<GroupProvider>();
    final groups = groupProvider.groups;
    final state = fileProvider.allFilesState;
    final files = fileProvider.allFiles;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('File'),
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
              hintText: 'Cari nama file atau kelompok...',
              onChanged: (value) {
                fileProvider.setFilters(searchQuery: value);
                _searchDebounce?.cancel();
                _searchDebounce = Timer(
                  const Duration(milliseconds: 350),
                  () {
                    if (mounted) {
                      fileProvider.loadAllFiles(silent: true, force: true);
                    }
                  },
                );
              },
            ),
          ),
          if (groups.isNotEmpty)
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                ),
                children: [
                  ChoiceChip(
                    label: const Text('Semua Kelompok'),
                    selected: fileProvider.selectedGroupFilter == null,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) {
                      fileProvider.setFilters(clearGroup: true);
                      fileProvider.loadAllFiles();
                    },
                  ),
                  ...groups.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(g.name),
                        selected: fileProvider.selectedGroupFilter == g.id,
                        selectedColor: AppColors.primaryLight,
                        onSelected: (_) {
                          fileProvider.setFilters(groupId: g.id);
                          fileProvider.loadAllFiles();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadData(force: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  AppSpacing.sm,
                  AppSpacing.pagePadding,
                  100,
                ),
                children: [
                  if (state.isLoading && !state.hasData)
                    const LoadingStateView(itemCount: 4)
                  else if (state.isError && !state.hasData)
                    ErrorStateView(
                      message: state.errorMessage ?? 'Gagal memuat file.',
                      onRetry: () => _loadData(),
                    )
                  else if (files.isEmpty)
                    EmptyStateView(
                      icon: Icons.folder_open_rounded,
                      title: 'Belum Ada File',
                      description:
                          'Unggah dokumen proyek kelompokmu agar mudah diakses dan diunduh seluruh anggota.',
                      actionLabel:
                          groups.isNotEmpty ? '+ Upload File' : null,
                      onAction: groups.isNotEmpty
                          ? () => UploadFileSheet.show(
                                context,
                                initialGroupId:
                                    fileProvider.selectedGroupFilter,
                              )
                          : null,
                    )
                  else
                    ...files.map((file) {
                      final isGroupOwner = groups.any(
                        (g) => g.id == file.groupId && g.isOwnedBy(currentUserId),
                      );
                      final canDelete =
                          isGroupOwner || file.uploadedBy == currentUserId;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FileCard(
                          file: file,
                          canDelete: canDelete,
                          onDownload: () async {
                            final url =
                                await fileProvider.downloadFile(file.id);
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
                                    content: Text(
                                      'Mengunduh ${file.fileName}...',
                                    ),
                                    backgroundColor: AppColors.primary,
                                  ),
                                );
                              }
                            }
                          },
                          onDelete: () => _handleDelete(file),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: groups.isNotEmpty
          ? FloatingActionButton.extended(
              heroTag: 'fab_global_files',
              onPressed: () => UploadFileSheet.show(
                context,
                initialGroupId: fileProvider.selectedGroupFilter,
              ),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Upload File'),
            )
          : null,
    );
  }
}

