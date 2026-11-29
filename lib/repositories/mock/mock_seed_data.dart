import '../../models/file_model.dart';
import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';

/// Penyimpanan in-memory bersama untuk seluruh `Mock*Repository`.
/// Memastikan perubahan di satu fitur (mis. centang tugas, tambah anggota, upload file)
/// langsung tercermin di layar lain secara sinkron.
class MockSeedData {
  MockSeedData() {
    reset();
  }

  String? currentUserId;

  final Map<String, String> passwords = {};
  final List<UserModel> users = [];
  final List<GroupModel> groups = [];
  final List<GroupMemberModel> members = [];
  final List<TaskModel> tasks = [];
  final List<FileModel> files = [];

  UserModel? get currentUser {
    if (currentUserId == null) return null;
    for (final user in users) {
      if (user.id == currentUserId) return user;
    }
    return null;
  }

  UserModel? findUserById(String? userId) {
    if (userId == null) return null;
    for (final user in users) {
      if (user.id == userId) return user;
    }
    return null;
  }

  GroupModel? findGroupById(String groupId) {
    for (final group in groups) {
      if (group.id == groupId) return group;
    }
    return null;
  }

  bool isUserMemberOf(String groupId, String userId) {
    return members.any((m) => m.groupId == groupId && m.userId == userId);
  }

  bool isUserOwnerOf(String groupId, String userId) {
    return members.any(
      (m) => m.groupId == groupId && m.userId == userId && m.isOwner,
    );
  }

  /// Menghitung ulang agregat `membersCount`, `tasksCount`, dan `completedTasksCount`
  /// seperti query `withCount` pada Laravel Eloquent.
  GroupModel hydrateGroupCounts(GroupModel group) {
    final groupMembers = members.where((m) => m.groupId == group.id).length;
    final groupTasks = tasks.where((t) => t.groupId == group.id).toList();
    final completed = groupTasks.where((t) => t.isDone).length;
    return group.copyWith(
      membersCount: groupMembers,
      tasksCount: groupTasks.length,
      completedTasksCount: completed,
    );
  }

  TaskModel hydrateTask(TaskModel task) {
    final assignee = findUserById(task.assigneeId);
    final group = findGroupById(task.groupId);
    return task.copyWith(
      assignee: assignee,
      clearAssigneeModel: assignee == null,
      groupName: group?.name,
    );
  }

  FileModel hydrateFile(FileModel file) {
    final uploader = findUserById(file.uploadedBy);
    final group = findGroupById(file.groupId);
    return file.copyWith(
      uploader: uploader,
      groupName: group?.name,
    );
  }

  void reset() {
    currentUserId = null;
    passwords.clear();
    users.clear();
    groups.clear();
    members.clear();
    tasks.clear();
    files.clear();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    users.addAll([
      UserModel(
        id: 'user_001',
        fullName: 'Budi Santoso',
        email: 'budi@email.com',
        createdAt: today.subtract(const Duration(days: 30)),
        updatedAt: today.subtract(const Duration(days: 2)),
      ),
      UserModel(
        id: 'user_002',
        fullName: 'Siti Rahayu',
        email: 'siti@email.com',
        createdAt: today.subtract(const Duration(days: 28)),
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      UserModel(
        id: 'user_003',
        fullName: 'Ahmad Fauzi',
        email: 'ahmad@email.com',
        createdAt: today.subtract(const Duration(days: 20)),
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      UserModel(
        id: 'user_004',
        fullName: 'Dewi Lestari',
        email: 'dewi@email.com',
        createdAt: today.subtract(const Duration(days: 15)),
        updatedAt: today,
      ),
      UserModel(
        id: 'user_005',
        fullName: 'Rizky Pratama',
        email: 'rizky@email.com',
        createdAt: today.subtract(const Duration(days: 10)),
        updatedAt: today,
      ),
    ]);

    passwords.addAll({
      'user_001': 'password123',
      'user_002': 'siti1234',
      'user_003': 'ahmad5678',
      'user_004': 'dewi1234',
      'user_005': 'rizky1234',
    });

    // Grup 1: Budi (user_001) sebagai Pemilik Kelompok (Owner)
    // Grup 2: Siti (user_002) sebagai Pemilik, Budi sebagai Anggota biasa
    // Grup 3: Budi sebagai Pemilik Kelompok kecil
    groups.addAll([
      GroupModel(
        id: 'group_001',
        name: 'Project Laravel',
        description:
            'Tugas Besar Pemrograman Web Lanjut — REST API & Sistem Akademik',
        ownerId: 'user_001',
        createdAt: today.subtract(const Duration(days: 14)),
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      GroupModel(
        id: 'group_002',
        name: 'Project Flutter',
        description:
            'Pemrograman Bergerak Mobile (PBM) — Aplikasi KelompokIn',
        ownerId: 'user_002',
        createdAt: today.subtract(const Duration(days: 12)),
        updatedAt: today,
      ),
      GroupModel(
        id: 'group_003',
        name: 'Riset Basis Data',
        description: 'Perancangan ERD, Normalisasi & Indexing PostgreSQL',
        ownerId: 'user_001',
        createdAt: today.subtract(const Duration(days: 7)),
        updatedAt: today,
      ),
    ]);

    members.addAll([
      // Project Laravel (4 anggota, Owner: Budi)
      GroupMemberModel(
        id: 'gm_001',
        groupId: 'group_001',
        userId: 'user_001',
        role: GroupRole.owner,
        joinedAt: today.subtract(const Duration(days: 14)),
      ),
      GroupMemberModel(
        id: 'gm_002',
        groupId: 'group_001',
        userId: 'user_002',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 13)),
      ),
      GroupMemberModel(
        id: 'gm_003',
        groupId: 'group_001',
        userId: 'user_003',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 13)),
      ),
      GroupMemberModel(
        id: 'gm_004',
        groupId: 'group_001',
        userId: 'user_004',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 11)),
      ),
      // Project Flutter (3 anggota, Owner: Siti, Budi = member)
      GroupMemberModel(
        id: 'gm_005',
        groupId: 'group_002',
        userId: 'user_002',
        role: GroupRole.owner,
        joinedAt: today.subtract(const Duration(days: 12)),
      ),
      GroupMemberModel(
        id: 'gm_006',
        groupId: 'group_002',
        userId: 'user_001',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 11)),
      ),
      GroupMemberModel(
        id: 'gm_007',
        groupId: 'group_002',
        userId: 'user_003',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 10)),
      ),
      // Riset Basis Data (2 anggota, Owner: Budi)
      GroupMemberModel(
        id: 'gm_008',
        groupId: 'group_003',
        userId: 'user_001',
        role: GroupRole.owner,
        joinedAt: today.subtract(const Duration(days: 7)),
      ),
      GroupMemberModel(
        id: 'gm_009',
        groupId: 'group_003',
        userId: 'user_004',
        role: GroupRole.member,
        joinedAt: today.subtract(const Duration(days: 6)),
      ),
    ]);

    tasks.addAll([
      TaskModel(
        id: 'task_001',
        groupId: 'group_001',
        assigneeId: 'user_001',
        createdBy: 'user_001',
        title: 'Setup Laravel Sanctum & Migrasi ERD',
        description:
            'Membuat migration untuk 5 tabel utama serta endpoint login/register Sanctum.',
        status: TaskStatus.done,
        priority: TaskPriority.high,
        dueDate: today.subtract(const Duration(days: 1)),
        completedAt: today.subtract(const Duration(days: 2)),
        createdAt: today.subtract(const Duration(days: 10)),
        updatedAt: today.subtract(const Duration(days: 2)),
      ),
      TaskModel(
        id: 'task_002',
        groupId: 'group_001',
        assigneeId: 'user_002',
        createdBy: 'user_001',
        title: 'Design UI / UX & Prototype Figma',
        description:
            'Menyelesaikan wireframe onboarding, dashboard, dan detail tugas tim.',
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        dueDate: today.add(const Duration(days: 2)),
        createdAt: today.subtract(const Duration(days: 8)),
        updatedAt: today,
      ),
      TaskModel(
        id: 'task_003',
        groupId: 'group_001',
        assigneeId: 'user_003',
        createdBy: 'user_001',
        title: 'Endpoint CRUD Tugas & File Upload',
        description:
            'Implementasi TaskController & FileController lengkap dengan validasi 10 MB.',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
        dueDate: today.add(const Duration(days: 5)),
        createdAt: today.subtract(const Duration(days: 6)),
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      TaskModel(
        id: 'task_004',
        groupId: 'group_001',
        assigneeId: 'user_004',
        createdBy: 'user_001',
        title: 'Laporan Akhir & Dokumentasi API',
        description:
            'Menyusun laporan BAB 1-4 dan koleksi Postman untuk presentasi.',
        status: TaskStatus.todo,
        priority: TaskPriority.low,
        dueDate: today.add(const Duration(days: 9)),
        createdAt: today.subtract(const Duration(days: 5)),
        updatedAt: today.subtract(const Duration(days: 2)),
      ),
      TaskModel(
        id: 'task_005',
        groupId: 'group_002',
        assigneeId: 'user_001',
        createdBy: 'user_002',
        title: 'Implementasi Design System Material 3',
        description:
            'Menyiapkan tema, komponen kartu, input form, dan state views reusable.',
        status: TaskStatus.done,
        priority: TaskPriority.high,
        dueDate: today,
        completedAt: today,
        createdAt: today.subtract(const Duration(days: 7)),
        updatedAt: today,
      ),
      TaskModel(
        id: 'task_006',
        groupId: 'group_002',
        assigneeId: 'user_002',
        createdBy: 'user_002',
        title: 'Halaman Kalender Deadline Interaktif',
        description:
            'Menampilkan marker tanggal deadline bulanan beserta list tugas terdekat.',
        status: TaskStatus.inProgress,
        priority: TaskPriority.medium,
        dueDate: today.add(const Duration(days: 3)),
        createdAt: today.subtract(const Duration(days: 5)),
        updatedAt: today,
      ),
      TaskModel(
        id: 'task_007',
        groupId: 'group_002',
        assigneeId: 'user_003',
        createdBy: 'user_002',
        title: 'Widget Test Alur Utama Aplikasi',
        description:
            'Menulis pengujian unit & widget untuk form login, tugas, dan upload file.',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
        dueDate: today.add(const Duration(days: 6)),
        createdAt: today.subtract(const Duration(days: 3)),
        updatedAt: today,
      ),
      TaskModel(
        id: 'task_008',
        groupId: 'group_003',
        assigneeId: 'user_004',
        createdBy: 'user_001',
        title: 'Normalisasi Skema 3NF & ERD Final',
        description:
            'Validasi relasi foreign key antar 5 tabel inti sebelum implementasi SQL.',
        status: TaskStatus.done,
        priority: TaskPriority.high,
        dueDate: today.subtract(const Duration(days: 2)),
        completedAt: today.subtract(const Duration(days: 2)),
        createdAt: today.subtract(const Duration(days: 6)),
        updatedAt: today.subtract(const Duration(days: 2)),
      ),
    ]);

    files.addAll([
      FileModel(
        id: 'file_001',
        groupId: 'group_001',
        uploadedBy: 'user_001',
        taskId: 'task_001',
        fileName: 'PRD_KelompokIn_Final.pdf',
        filePath: 'groups/group_001/PRD_KelompokIn_Final.pdf',
        fileUrl: 'https://storage.kelompokin.local/PRD_KelompokIn_Final.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 2457600, // 2.34 MB
        createdAt: today.subtract(const Duration(days: 3)),
        updatedAt: today.subtract(const Duration(days: 3)),
      ),
      FileModel(
        id: 'file_002',
        groupId: 'group_001',
        uploadedBy: 'user_002',
        taskId: 'task_002',
        fileName: 'Wireframe_UI_KelompokIn.png',
        filePath: 'groups/group_001/Wireframe_UI_KelompokIn.png',
        fileUrl: 'https://storage.kelompokin.local/Wireframe_UI_KelompokIn.png',
        mimeType: 'image/png',
        fileSizeBytes: 1580000, // 1.51 MB
        createdAt: today.subtract(const Duration(days: 2)),
        updatedAt: today.subtract(const Duration(days: 2)),
      ),
      FileModel(
        id: 'file_003',
        groupId: 'group_002',
        uploadedBy: 'user_001',
        taskId: 'task_005',
        fileName: 'Modul_Arsitektur_Flutter.docx',
        filePath: 'groups/group_002/Modul_Arsitektur_Flutter.docx',
        fileUrl:
            'https://storage.kelompokin.local/Modul_Arsitektur_Flutter.docx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        fileSizeBytes: 942080, // 920 KB
        createdAt: today.subtract(const Duration(days: 1)),
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      FileModel(
        id: 'file_004',
        groupId: 'group_003',
        uploadedBy: 'user_004',
        taskId: 'task_008',
        fileName: 'ERD_Schema_Dump.zip',
        filePath: 'groups/group_003/ERD_Schema_Dump.zip',
        fileUrl: 'https://storage.kelompokin.local/ERD_Schema_Dump.zip',
        mimeType: 'application/zip',
        fileSizeBytes: 4194304, // 4.00 MB
        createdAt: today,
        updatedAt: today,
      ),
    ]);
  }
}

