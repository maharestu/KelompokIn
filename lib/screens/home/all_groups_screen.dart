import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/group_card.dart';
import '../../widgets/state_views.dart';

/// Halaman daftar seluruh kelompok milik pengguna (`Lihat Semua` dari Dashboard).
class AllGroupsScreen extends StatefulWidget {
  const AllGroupsScreen({super.key});

  @override
  State<AllGroupsScreen> createState() => _AllGroupsScreenState();
}

class _AllGroupsScreenState extends State<AllGroupsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().currentUser?.id;
    final groupProvider = context.watch<GroupProvider>();
    final state = groupProvider.groupsState;

    final lower = _query.trim().toLowerCase();
    final filtered = lower.isEmpty
        ? groupProvider.groups
        : groupProvider.groups
            .where(
              (g) =>
                  g.name.toLowerCase().contains(lower) ||
                  (g.description?.toLowerCase().contains(lower) ?? false),
            )
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Semua Kelompok'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              AppSpacing.sm,
              AppSpacing.pagePadding,
              AppSpacing.md,
            ),
            child: AppSearchBar(
              controller: _searchController,
              hintText: 'Cari nama kelompok atau mata kuliah...',
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => groupProvider.loadGroups(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  AppSpacing.sm,
                  AppSpacing.pagePadding,
                  100,
                ),
                children: [
                  if (state.isLoading && !state.hasData)
                    const LoadingStateView(itemCount: 3, itemHeight: 96)
                  else if (state.isError && !state.hasData)
                    ErrorStateView(
                      message: state.errorMessage ?? 'Gagal memuat kelompok.',
                      onRetry: () => groupProvider.loadGroups(),
                    )
                  else if (filtered.isEmpty)
                    EmptyStateView(
                      icon: Icons.groups_outlined,
                      title: 'Tidak Ada Kelompok',
                      description: lower.isEmpty
                          ? 'Kamu belum tergabung dalam kelompok mana pun.'
                          : 'Tidak ditemukan kelompok untuk "$_query".',
                      actionLabel: lower.isEmpty ? '+ Buat Kelompok Baru' : null,
                      onAction: lower.isEmpty
                          ? () => context.push(AppRoutes.createGroup)
                          : null,
                    )
                  else
                    ...filtered.map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GroupCard(
                          group: group,
                          isOwner: group.isOwnedBy(userId),
                          onTap: () => context.push(
                            AppRoutes.groupDetailPath(group.id),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          child: AppButton(
            label: '+ Buat Kelompok Baru',
            onPressed: () => context.push(AppRoutes.createGroup),
          ),
        ),
      ),
    );
  }
}

