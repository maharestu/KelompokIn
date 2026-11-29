import 'package:flutter_test/flutter_test.dart';
import 'package:kelompokin/core/errors/app_exception.dart';
import 'package:kelompokin/core/network/token_storage.dart';
import 'package:kelompokin/core/utils/file_formatter.dart';
import 'package:kelompokin/models/auth_response_model.dart';
import 'package:kelompokin/models/file_model.dart';
import 'package:kelompokin/models/group_member_model.dart';
import 'package:kelompokin/models/group_model.dart';
import 'package:kelompokin/models/task_model.dart';
import 'package:kelompokin/models/user_model.dart';
import 'package:kelompokin/repositories/mock/mock_auth_repository.dart';
import 'package:kelompokin/repositories/mock/mock_file_repository.dart';
import 'package:kelompokin/repositories/mock/mock_group_repository.dart';
import 'package:kelompokin/repositories/mock/mock_seed_data.dart';
import 'package:kelompokin/repositories/mock/mock_task_repository.dart';

void main() {
  group('ERD Models snake_case JSON serialization', () {
    test('UserModel & AuthResponseModel roundtrip', () {
      final json = {
        'token': '1|sanctum_token',
        'token_type': 'Bearer',
        'user': {
          'id': 10,
          'full_name': 'Budi Santoso',
          'email': 'budi@email.com',
          'avatar_url': null,
          'created_at': '2026-10-01T10:00:00.000Z',
          'updated_at': '2026-10-02T10:00:00.000Z',
        },
      };

      final auth = AuthResponseModel.fromJson(json);
      expect(auth.token, '1|sanctum_token');
      expect(auth.user.id, '10');
      expect(auth.user.fullName, 'Budi Santoso');
      expect(auth.toJson()['user']['full_name'], 'Budi Santoso');
    });

    test('GroupModel, GroupMemberModel, TaskModel, FileModel roundtrip', () {
      final group = GroupModel.fromJson({
        'id': 1,
        'name': 'Project Laravel',
        'description': 'REST API',
        'owner_id': 10,
        'members_count': 4,
        'tasks_count': 4,
        'completed_tasks_count': 1,
      });
      expect(group.progressPercent, 25);
      expect(group.toJson()['owner_id'], '10');

      final member = GroupMemberModel.fromJson({
        'id': 2,
        'group_id': 1,
        'user_id': 10,
        'role': 'owner',
        'user': {
          'id': 10,
          'full_name': 'Budi Santoso',
          'email': 'budi@email.com',
        },
      });
      expect(member.isOwner, isTrue);
      expect(member.toJson()['role'], 'owner');

      final task = TaskModel.fromJson({
        'id': 3,
        'group_id': 1,
        'assignee_id': 10,
        'created_by': 10,
        'title': 'Setup Sanctum',
        'status': 'in_progress',
        'priority': 'high',
        'due_date': '2026-11-30T00:00:00.000Z',
      });
      expect(task.status, TaskStatus.inProgress);
      expect(task.priority, TaskPriority.high);
      expect(task.toJson()['due_date'], isNotNull);

      final file = FileModel.fromJson({
        'id': 4,
        'group_id': 1,
        'uploaded_by': 10,
        'task_id': 3,
        'file_name': 'PRD.pdf',
        'file_path': 'groups/1/PRD.pdf',
        'mime_type': 'application/pdf',
        'file_size_bytes': 102400,
      });
      expect(file.fileSizeBytes, 102400);
      expect(file.toJson()['file_size_bytes'], 102400);
    });
  });

  group('Mock Repositories & Role Guards', () {
    late MockSeedData store;
    late InMemoryTokenStorage tokenStorage;
    late MockAuthRepository authRepo;
    late MockGroupRepository groupRepo;
    late MockTaskRepository taskRepo;
    late MockFileRepository fileRepo;

    setUp(() async {
      store = MockSeedData();
      tokenStorage = InMemoryTokenStorage();
      authRepo = MockAuthRepository(store, tokenStorage, delay: Duration.zero);
      groupRepo = MockGroupRepository(store, delay: Duration.zero);
      taskRepo = MockTaskRepository(store, delay: Duration.zero);
      fileRepo = MockFileRepository(store, delay: Duration.zero);

      await authRepo.login(
        email: 'budi@email.com',
        password: 'password123',
      );
    });

    test('Auth handles duplicate email ValidationException (422)', () async {
      await expectLater(
        authRepo.register(
          fullName: 'Budi Lain',
          email: 'budi@email.com',
          password: 'password123',
          passwordConfirmation: 'password123',
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('Owner vs Member permissions enforced on GroupRepository', () async {
      // group_001 owned by user_001 (Budi) -> update allowed
      final updated = await groupRepo.updateGroup(
        groupId: 'group_001',
        name: 'Project Laravel Updated',
      );
      expect(updated.name, 'Project Laravel Updated');

      // group_002 owned by user_002 (Siti), Budi is member -> ForbiddenException
      await expectLater(
        groupRepo.updateGroup(
          groupId: 'group_002',
          name: 'Hack Name',
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('Task status toggle updates group and individual progress', () async {
      final before = await taskRepo.getGroupProgress('group_001');
      expect(before.completedTasks, 1);
      expect(before.totalTasks, 4);

      await taskRepo.updateTaskStatus(
        taskId: 'task_002',
        status: TaskStatus.done,
      );

      final after = await taskRepo.getGroupProgress('group_001');
      expect(after.completedTasks, 2);
      expect(after.progressPercent, 50);
    });

    test('File upload rejects files larger than 10 MB', () async {
      await expectLater(
        fileRepo.uploadFile(
          groupId: 'group_001',
          fileName: 'TooBig.zip',
          mimeType: 'application/zip',
          fileSizeBytes: FileFormatter.maxUploadBytes + 1,
        ),
        throwsA(isA<ValidationException>()),
      );

      final uploaded = await fileRepo.uploadFile(
        groupId: 'group_001',
        fileName: 'Valid.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 512000,
      );
      expect(uploaded.fileName, 'Valid.pdf');
    });
  });
}
