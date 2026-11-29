import 'package:flutter_test/flutter_test.dart';
import 'package:kelompokin/core/network/api_client.dart';
import 'package:kelompokin/core/network/token_storage.dart';
import 'package:kelompokin/models/task_model.dart';
import 'package:kelompokin/repositories/api/laravel_auth_repository.dart';
import 'package:kelompokin/repositories/api/laravel_group_repository.dart';
import 'package:kelompokin/repositories/api/laravel_task_repository.dart';

class _FakeApiClient implements ApiClient {
  String? lastMethod;
  String? lastPath;
  Map<String, dynamic>? lastBody;
  Map<String, dynamic>? lastQuery;
  Map<String, dynamic> nextResponse = const {};

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    lastMethod = 'GET';
    lastPath = path;
    lastQuery = queryParameters;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    lastMethod = 'PUT';
    lastPath = path;
    lastBody = body;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    lastMethod = 'PATCH';
    lastPath = path;
    lastBody = body;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> delete(String path) async {
    lastMethod = 'DELETE';
    lastPath = path;
    return nextResponse;
  }
}

void main() {
  group('Laravel Repositories contract alignment', () {
    test('LaravelAuthRepository login saves token and parses Sanctum payload',
        () async {
      final client = _FakeApiClient()
        ..nextResponse = {
          'token': '1|laravel_sanctum_token',
          'token_type': 'Bearer',
          'user': {
            'id': '1',
            'full_name': 'Budi Santoso',
            'email': 'budi@email.com',
          },
        };
      final tokenStorage = InMemoryTokenStorage();
      final repo = LaravelAuthRepository(client, tokenStorage);

      final result = await repo.login(
        email: 'budi@email.com',
        password: 'password123',
      );

      expect(client.lastMethod, 'POST');
      expect(client.lastPath, '/auth/login');
      expect(result.user.fullName, 'Budi Santoso');
      expect(await tokenStorage.getToken(), '1|laravel_sanctum_token');
    });

    test('LaravelGroupRepository parses data list & available users', () async {
      final client = _FakeApiClient()
        ..nextResponse = {
          'data': [
            {
              'id': '1',
              'name': 'Project Laravel',
              'owner_id': '1',
              'members_count': 4,
              'tasks_count': 4,
              'completed_tasks_count': 1,
            },
          ],
        };
      final repo = LaravelGroupRepository(client);
      final groups = await repo.getMyGroups(searchQuery: 'Laravel');

      expect(client.lastPath, '/groups');
      expect(client.lastQuery, {'search': 'Laravel'});
      expect(groups.single.progressPercent, 25);
    });

    test('LaravelTaskRepository sends integer IDs and parses progress summary',
        () async {
      final client = _FakeApiClient()
        ..nextResponse = {
          'group_id': '1',
          'total_tasks': 4,
          'completed_tasks': 2,
          'in_progress_tasks': 1,
          'todo_tasks': 1,
          'member_progress': [
            {
              'user': {
                'id': '1',
                'full_name': 'Budi Santoso',
                'email': 'budi@email.com',
              },
              'is_owner': true,
              'total_tasks': 2,
              'completed_tasks': 2,
            },
          ],
        };
      final repo = LaravelTaskRepository(client);
      final summary = await repo.getGroupProgress('1');

      expect(client.lastPath, '/groups/1/progress');
      expect(summary.progressPercent, 50);
      expect(summary.memberProgress.single.progressPercent, 100);

      client.nextResponse = {
        'id': '9',
        'group_id': '1',
        'assignee_id': '2',
        'created_by': '1',
        'title': 'Integrasi API',
        'status': 'todo',
        'priority': 'high',
        'due_date': '2026-12-01T00:00:00.000Z',
      };
      final created = await repo.createTask(
        groupId: '1',
        title: 'Integrasi API',
        assigneeId: '2',
        priority: TaskPriority.high,
        dueDate: DateTime.utc(2026, 12, 1),
      );
      expect(client.lastBody?['group_id'], 1);
      expect(client.lastBody?['assignee_id'], 2);
      expect(created.title, 'Integrasi API');
    });
  });
}

