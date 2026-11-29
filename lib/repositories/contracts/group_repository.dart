import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';

/// Kontrak abstrak manajemen kelompok dan anggota (`groups` & `group_members`).
abstract interface class GroupRepository {
  Future<List<GroupModel>> getMyGroups({String? searchQuery});

  Future<GroupModel> getGroupById(String groupId);

  Future<GroupModel> createGroup({
    required String name,
    String? description,
  });

  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    String? description,
  });

  Future<void> deleteGroup(String groupId);

  Future<List<GroupMemberModel>> getGroupMembers(String groupId);

  Future<GroupMemberModel> addMember({
    required String groupId,
    required String email,
    GroupRole role = GroupRole.member,
  });

  Future<void> removeMember({
    required String groupId,
    required String memberId,
  });

  /// Mengambil daftar kandidat user yang belum bergabung ke kelompok terkait.
  Future<List<UserModel>> searchAvailableUsers({
    required String groupId,
    String query = '',
  });
}

