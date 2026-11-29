import '../../core/errors/app_exception.dart';
import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';
import '../contracts/group_repository.dart';
import 'mock_seed_data.dart';

class MockGroupRepository implements GroupRepository {
  final MockSeedData _store;
  final Duration delay;

  MockGroupRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 400),
  });

  String _requireUserId() {
    final userId = _store.currentUserId;
    if (userId == null) throw const UnauthorizedException();
    return userId;
  }

  @override
  Future<List<GroupModel>> getMyGroups({String? searchQuery}) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final myGroupIds = _store.members
        .where((m) => m.userId == userId)
        .map((m) => m.groupId)
        .toSet();

    var results = _store.groups
        .where((g) => myGroupIds.contains(g.id))
        .map(_store.hydrateGroupCounts)
        .toList();

    final query = searchQuery?.trim().toLowerCase() ?? '';
    if (query.isNotEmpty) {
      results = results
          .where(
            (g) =>
                g.name.toLowerCase().contains(query) ||
                (g.description?.toLowerCase().contains(query) ?? false),
          )
          .toList();
    }

    return results;
  }

  @override
  Future<GroupModel> getGroupById(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final userId = _requireUserId();

    final group = _store.findGroupById(groupId);
    if (group == null) {
      throw const NotFoundException('Kelompok tidak ditemukan.');
    }
    if (!_store.isUserMemberOf(groupId, userId)) {
      throw const ForbiddenException(
        'Anda bukan anggota dari kelompok ini.',
      );
    }

    return _store.hydrateGroupCounts(group);
  }

  @override
  Future<GroupModel> createGroup({
    required String name,
    String? description,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ValidationException(
        'Nama kelompok wajib diisi.',
        errors: {
          'name': ['Nama kelompok wajib diisi.'],
        },
      );
    }

    final now = DateTime.now();
    final newGroup = GroupModel(
      id: 'group_${now.millisecondsSinceEpoch}',
      name: trimmedName,
      description: description?.trim().isEmpty ?? true
          ? null
          : description!.trim(),
      ownerId: userId,
      createdAt: now,
      updatedAt: now,
    );

    _store.groups.insert(0, newGroup);
    _store.members.add(
      GroupMemberModel(
        id: 'gm_${now.millisecondsSinceEpoch}',
        groupId: newGroup.id,
        userId: userId,
        role: GroupRole.owner,
        joinedAt: now,
      ),
    );

    return _store.hydrateGroupCounts(newGroup);
  }

  @override
  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    String? description,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final index = _store.groups.indexWhere((g) => g.id == groupId);
    if (index == -1) {
      throw const NotFoundException('Kelompok tidak ditemukan.');
    }
    if (!_store.isUserOwnerOf(groupId, userId)) {
      throw const ForbiddenException(
        'Hanya Pemilik Kelompok yang dapat mengubah data kelompok.',
      );
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ValidationException(
        'Nama kelompok wajib diisi.',
        errors: {
          'name': ['Nama kelompok wajib diisi.'],
        },
      );
    }

    final updated = _store.groups[index].copyWith(
      name: trimmedName,
      description: description?.trim().isEmpty ?? true
          ? null
          : description!.trim(),
      updatedAt: DateTime.now(),
    );
    _store.groups[index] = updated;
    return _store.hydrateGroupCounts(updated);
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    final group = _store.findGroupById(groupId);
    if (group == null) {
      throw const NotFoundException('Kelompok tidak ditemukan.');
    }
    if (!_store.isUserOwnerOf(groupId, userId)) {
      throw const ForbiddenException(
        'Hanya Pemilik Kelompok yang dapat menghapus kelompok.',
      );
    }

    _store.groups.removeWhere((g) => g.id == groupId);
    _store.members.removeWhere((m) => m.groupId == groupId);
    _store.tasks.removeWhere((t) => t.groupId == groupId);
    _store.files.removeWhere((f) => f.groupId == groupId);
  }

  @override
  Future<List<GroupMemberModel>> getGroupMembers(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final userId = _requireUserId();

    if (!_store.isUserMemberOf(groupId, userId)) {
      throw const ForbiddenException('Anda tidak memiliki akses ke anggota.');
    }

    final list = _store.members
        .where((m) => m.groupId == groupId)
        .map((m) => m.copyWith(user: _store.findUserById(m.userId)))
        .toList();

    // Tampilkan Pemilik Kelompok di urutan paling atas
    list.sort((a, b) {
      if (a.isOwner && !b.isOwner) return -1;
      if (!a.isOwner && b.isOwner) return 1;
      return (a.user?.fullName ?? '').compareTo(b.user?.fullName ?? '');
    });
    return list;
  }

  @override
  Future<GroupMemberModel> addMember({
    required String groupId,
    required String email,
    GroupRole role = GroupRole.member,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    if (!_store.isUserOwnerOf(groupId, userId)) {
      throw const ForbiddenException(
        'Hanya Pemilik Kelompok yang dapat menambah anggota.',
      );
    }

    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      throw const ValidationException(
        'Email mahasiswa wajib diisi.',
        errors: {
          'email': ['Masukkan alamat email anggota yang ingin ditambahkan.'],
        },
      );
    }

    UserModel? targetUser;
    for (final user in _store.users) {
      if (user.email.toLowerCase() == normalizedEmail) {
        targetUser = user;
        break;
      }
    }

    if (targetUser == null) {
      throw const ValidationException(
        'Pengguna tidak ditemukan.',
        errors: {
          'email': ['Email belum terdaftar sebagai pengguna KelompokIn.'],
        },
      );
    }

    if (_store.isUserMemberOf(groupId, targetUser.id)) {
      throw const ValidationException(
        'Pengguna sudah menjadi anggota.',
        errors: {
          'email': ['Mahasiswa ini sudah tergabung di dalam kelompok.'],
        },
      );
    }

    final now = DateTime.now();
    final newMember = GroupMemberModel(
      id: 'gm_${now.millisecondsSinceEpoch}',
      groupId: groupId,
      userId: targetUser.id,
      role: role == GroupRole.owner ? GroupRole.member : role,
      joinedAt: now,
      user: targetUser,
    );
    _store.members.add(newMember);
    return newMember;
  }

  @override
  Future<void> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    await Future.delayed(delay);
    final userId = _requireUserId();

    if (!_store.isUserOwnerOf(groupId, userId)) {
      throw const ForbiddenException(
        'Hanya Pemilik Kelompok yang dapat mengeluarkan anggota.',
      );
    }

    final index = _store.members.indexWhere(
      (m) => m.groupId == groupId && m.id == memberId,
    );
    if (index == -1) {
      throw const NotFoundException('Anggota tidak ditemukan.');
    }
    final target = _store.members[index];
    if (target.isOwner) {
      throw const ForbiddenException(
        'Pemilik Kelompok tidak dapat dikeluarkan dari kelompok.',
      );
    }

    _store.members.removeAt(index);

    // Lepaskan penanggung jawab tugas yang sebelumnya dipegang anggota tersebut
    for (var i = 0; i < _store.tasks.length; i++) {
      final task = _store.tasks[i];
      if (task.groupId == groupId && task.assigneeId == target.userId) {
        _store.tasks[i] = task.copyWith(
          clearAssignee: true,
          clearAssigneeModel: true,
        );
      }
    }
  }

  @override
  Future<List<UserModel>> searchAvailableUsers({
    required String groupId,
    String query = '',
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final memberUserIds = _store.members
        .where((m) => m.groupId == groupId)
        .map((m) => m.userId)
        .toSet();

    final normalized = query.trim().toLowerCase();
    return _store.users.where((user) {
      if (memberUserIds.contains(user.id)) return false;
      if (normalized.isEmpty) return true;
      return user.fullName.toLowerCase().contains(normalized) ||
          user.email.toLowerCase().contains(normalized);
    }).toList();
  }
}

