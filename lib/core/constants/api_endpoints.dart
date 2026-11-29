/// Konstanta endpoint Laravel REST API (Sanctum) siap pakai untuk fase integrasi.
abstract final class ApiEndpoints {
  static const String baseUrl = 'https://api.kelompokin.local/api/v1';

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

  // Tasks & Progress
  static const String tasks = '/tasks';
  static String groupTasks(String groupId) => '/groups/$groupId/tasks';
  static String taskDetail(String taskId) => '/tasks/$taskId';
  static String groupProgress(String groupId) => '/groups/$groupId/progress';

  // Files
  static const String files = '/files';
  static String groupFiles(String groupId) => '/groups/$groupId/files';
  static String fileDetail(String fileId) => '/files/$fileId';
}

