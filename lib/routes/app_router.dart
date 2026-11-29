import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/file/global_files_screen.dart';
import '../screens/group/group_detail_screen.dart';
import '../screens/group/group_form_screen.dart';
import '../screens/home/all_groups_screen.dart';
import '../screens/home/home_dashboard_screen.dart';
import '../screens/profile/account_screen.dart';
import '../screens/profile/change_password_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/info_pages.dart';
import '../screens/shell/main_shell_screen.dart';
import '../screens/task/deadline_calendar_screen.dart';
import '../screens/task/global_tasks_screen.dart';
import '../screens/task/task_detail_screen.dart';
import '../screens/task/task_form_screen.dart';
import '../screens/task/task_progress_screen.dart';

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
  static const String createTaskGlobal = '/tasks/new';
  static const String calendar = '/calendar';

  static const String editProfile = '/account/edit';
  static const String changePassword = '/account/password';
  static const String help = '/account/help';
  static const String about = '/account/about';

  static String groupDetailPath(String groupId) => '/groups/$groupId';
  static String editGroupPath(String groupId) => '/groups/$groupId/edit';
  static String groupProgressPath(String groupId) =>
      '/groups/$groupId/progress';
  static String createGroupTaskPath(String groupId) =>
      '/groups/$groupId/tasks/new';
  static String taskDetailPath(String taskId) => '/tasks/$taskId';
  static String editTaskPath(String taskId) => '/tasks/$taskId/edit';
}

/// Konfigurasi GoRouter lengkap dengan Auth Guard dan StatefulShellRoute 4 tab utama.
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
                builder: (context, state) => const GlobalTasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.files,
                builder: (context, state) => const GlobalFilesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) => const AccountScreen(),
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
        builder: (context, state) => TaskProgressScreen(
          groupId: state.pathParameters['groupId']!,
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/tasks/new',
        builder: (context, state) => TaskFormScreen(
          groupId: state.pathParameters['groupId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.createTaskGlobal,
        builder: (context, state) => const TaskFormScreen(),
      ),
      GoRoute(
        path: '/tasks/:taskId',
        builder: (context, state) => TaskDetailScreen(
          taskId: state.pathParameters['taskId']!,
        ),
      ),
      GoRoute(
        path: '/tasks/:taskId/edit',
        builder: (context, state) => TaskFormScreen(
          taskId: state.pathParameters['taskId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.calendar,
        builder: (context, state) => const DeadlineCalendarScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.help,
        builder: (context, state) => const InfoPageScreen(isAbout: false),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const InfoPageScreen(isAbout: true),
      ),
    ],
  );
}
