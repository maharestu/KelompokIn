import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_button.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/user_avatar.dart';

/// Tab `Akun` sesuai desain Figma (`3:8020`) tanpa menu notifikasi.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final groupCount = context.watch<GroupProvider>().groups.length;
    final taskCount = context.watch<TaskProvider>().allTasks.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pagePadding,
            AppSpacing.xl,
            AppSpacing.pagePadding,
            AppSpacing.xxxl,
          ),
          children: [
            const Text(
              'Akun',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                UserAvatar(
                  name: user?.fullName ?? 'U',
                  seedId: user?.id,
                  size: 76,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Pengguna',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '-',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$groupCount Kelompok · $taskCount Tugas',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Material(
              color: AppColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _AccountMenuItem(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Edit Profil',
                    onTap: () => context.push(AppRoutes.editProfile),
                  ),
                  const Divider(),
                  _AccountMenuItem(
                    icon: Icons.calendar_month_outlined,
                    title: 'Kalender Deadline',
                    onTap: () => context.push(AppRoutes.calendar),
                  ),
                  const Divider(),
                  _AccountMenuItem(
                    icon: Icons.verified_user_outlined,
                    title: 'Keamanan & Password',
                    onTap: () => context.push(AppRoutes.changePassword),
                  ),
                  const Divider(),
                  _AccountMenuItem(
                    icon: Icons.help_outline_rounded,
                    title: 'Bantuan',
                    onTap: () => context.push(AppRoutes.help),
                  ),
                  const Divider(),
                  _AccountMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang KelompokIn',
                    onTap: () => context.push(AppRoutes.about),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            AppButton(
              label: 'Keluar',
              variant: AppButtonVariant.outlined,
              icon: Icons.logout_rounded,
              isLoading: auth.isLoading,
              onPressed: () async {
                final confirmed = await ConfirmDialog.show(
                  context,
                  title: 'Keluar Akun',
                  message:
                      'Apakah kamu yakin ingin keluar dari akun ${user?.fullName ?? ''}?'.trim(),
                  confirmLabel: 'Keluar',
                  isDestructive: true,
                );
                if (confirmed && context.mounted) {
                  await context.read<AuthProvider>().logout();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _AccountMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(icon, color: AppColors.textPrimary, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textMuted,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

