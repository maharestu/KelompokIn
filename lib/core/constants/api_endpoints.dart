import 'package:flutter/foundation.dart';

/// Konstanta endpoint Laravel REST API (Sanctum).
abstract final class ApiEndpoints {
  static String get baseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) return envUrl;
    if (kIsWeb) return 'http://localhost:8000/api/v1';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://localhost:8000/api/v1';
  }

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String me = '/auth/me';
  static const String updateProfile = '/auth/profile';
  static const String changePassword = '/auth/password';

  // Groups & Members
  static const String groups = '/groups';
  static String groupDetail(String groupId) => '/groups/$groupId';
  static String groupMembers(String groupId) => '/groups/$groupId/members';
  static String removeGroupMember(String groupId, String memberId) =>
      '/groups/$groupId/members/$memberId';
  static String groupAvailableUsers(String groupId) =>
      '/groups/$groupId/available-users';

  // Tasks & Progress
  static const String tasks = '/tasks';
  static String groupTasks(String groupId) => '/groups/$groupId/tasks';
  static String taskDetail(String taskId) => '/tasks/$taskId';
  static String updateTaskStatus(String taskId) => '/tasks/$taskId/status';
  static String groupProgress(String groupId) => '/groups/$groupId/progress';

  // Files
  static const String files = '/files';
  static String groupFiles(String groupId) => '/groups/$groupId/files';
  static String fileDetail(String fileId) => '/files/$fileId';
  static String downloadFile(String fileId) => '/files/$fileId/download';
}
