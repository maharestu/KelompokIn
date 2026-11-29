import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/group/group_detail_screen.dart';
import '../screens/group/group_form_screen.dart';
import '../screens/home/all_groups_screen.dart';
import '../screens/home/home_dashboard_screen.dart';
import '../screens/shell/main_shell_screen.dart';
import '../widgets/app_button.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/state_views.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  static const String home = '/home';
  static const String tasks = '/tasks';
  static const String files = '/files';
  static const String account = '/account';

  static const String allGroups = '/groups';
  static const String createGroup = '/groups/new';
  static const String calendar = '/calendar';

  static String groupDetailPath(String groupId) => '/groups/$groupId';
  static String editGroupPath(String groupId) => '/groups/$groupId/edit';
  static String groupProgressPath(String groupId) =>
      '/groups/$groupId/progress';
  static String createGroupTaskPath(String groupId) =>
      '/groups/$groupId/tasks/new';
  static String uploadGroupFilePath(String groupId) =>
      '/groups/$groupId/files/upload';
  static String taskDetailPath(String taskId) => '/tasks/$taskId';
}

/// Konfigurasi GoRouter dengan Auth Guard dan StatefulShellRoute untuk 4 tab utama.
class AppRouter {
  final AuthProvider authProvider;

  AppRouter(this.authProvider);

  late final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authProvider,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isAuthRoute = location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.forgotPassword;

      if (!authProvider.isInitialized) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (!authProvider.isAuthenticated) {
        if (!authProvider.hasSeenOnboarding) {
          return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
        }
        return isAuthRoute ? null : AppRoutes.login;
      }

      if (location == AppRoutes.splash ||
          location == AppRoutes.onboarding ||
          isAuthRoute) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tasks,
                builder: (context, state) => const _PendingPhaseScreen(
                  title: 'Tugas',
                  description:
                      'Daftar tugas lintas kelompok, progres, dan kalender deadline akan dibangun pada Fase 4.',
                  icon: Icons.assignment_rounded,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.files,
                builder: (context, state) => const _PendingPhaseScreen(
                  title: 'File',
                  description:
                      'Repositori file kelompok dan unggah dokumen akan dibangun pada Fase 5.',
                  icon: Icons.folder_rounded,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) => const _AccountPlaceholderScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.allGroups,
        builder: (context, state) => const AllGroupsScreen(),
      ),
      GoRoute(
        path: AppRoutes.createGroup,
        builder: (context, state) => const GroupFormScreen(),
      ),
      GoRoute(
        path: '/groups/:groupId',
        builder: (context, state) => GroupDetailScreen(
          groupId: state.pathParameters['groupId']!,
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/edit',
        builder: (context, state) => GroupFormScreen(
          groupId: state.pathParameters['groupId'],
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/progress',
        builder: (context, state) => const _PendingPhaseScreen(
          title: 'Progress Tugas',
          description:
              'Rincian progres kelompok dan per anggota akan dibangun pada Fase 4.',
          icon: Icons.bar_chart_rounded,
          showBack: true,
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/tasks/new',
        builder: (context, state) => const _PendingPhaseScreen(
          title: 'Tambah Tugas',
          description: 'Form tambah/edit tugas akan dibangun pada Fase 4.',
          icon: Icons.add_task_rounded,
          showBack: true,
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/files/upload',
        builder: (context, state) => const _PendingPhaseScreen(
          title: 'Upload File',
          description:
              'Form upload file dengan validasi 10 MB akan dibangun pada Fase 5.',
          icon: Icons.cloud_upload_rounded,
          showBack: true,
        ),
      ),
      GoRoute(
        path: '/tasks/:taskId',
        builder: (context, state) => const _PendingPhaseScreen(
          title: 'Detail Tugas',
          description: 'Detail tugas lengkap akan dibangun pada Fase 4.',
          icon: Icons.task_alt_rounded,
          showBack: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.calendar,
        builder: (context, state) => const _PendingPhaseScreen(
          title: 'Kalender Deadline',
          description:
              'Kalender deadline bulanan interaktif akan dibangun pada Fase 4.',
          icon: Icons.calendar_month_rounded,
          showBack: true,
        ),
      ),
    ],
  );
}

class _PendingPhaseScreen extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool showBack;

  const _PendingPhaseScreen({
    required this.title,
    required this.description,
    required this.icon,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: showBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => context.pop(),
              )
            : null,
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        child: EmptyStateView(
          icon: icon,
          title: title,
          description: description,
        ),
      ),
    );
  }
}

class _AccountPlaceholderScreen extends StatelessWidget {
  const _AccountPlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EmptyStateView(
              icon: Icons.person_rounded,
              title: user?.fullName ?? 'Pengguna',
              description:
                  '${user?.email ?? '-'}\n\nHalaman profil lengkap akan dibangun pada Fase 5.',
            ),
            const Spacer(),
            AppButton(
              label: 'Keluar',
              variant: AppButtonVariant.danger,
              icon: Icons.logout_rounded,
              isLoading: auth.isLoading,
              onPressed: () async {
                final confirmed = await ConfirmDialog.show(
                  context,
                  title: 'Keluar Akun',
                  message: 'Apakah kamu yakin ingin keluar dari sesi saat ini?',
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
