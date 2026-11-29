import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';
import '../contracts/group_repository.dart';

/// Implementasi `GroupRepository` terhubung ke Laravel REST API.
class LaravelGroupRepository implements GroupRepository {
  final ApiClient _client;

  LaravelGroupRepository(this._client);

  @override
  Future<List<GroupModel>> getMyGroups({String? searchQuery}) async {
    final query = searchQuery?.trim() ?? '';
    final json = await _client.get(
      ApiEndpoints.groups,
      queryParameters: query.isEmpty ? null : {'search': query},
    );
    final items = json['data'] as List<dynamic>? ?? const [];
    return items
        .map((e) => GroupModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<GroupModel> getGroupById(String groupId) async {
    final json = await _client.get(ApiEndpoints.groupDetail(groupId));
    return GroupModel.fromJson(json);
  }

  @override
  Future<GroupModel> createGroup({
    required String name,
    String? description,
  }) async {
    final json = await _client.post(
      ApiEndpoints.groups,
      body: {
        'name': name.trim(),
        'description': description?.trim().isEmpty ?? true
            ? null
            : description!.trim(),
      },
    );
    return GroupModel.fromJson(json);
  }

  @override
  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    String? description,
  }) async {
    final json = await _client.put(
      ApiEndpoints.groupDetail(groupId),
      body: {
        'name': name.trim(),
        'description': description?.trim().isEmpty ?? true
            ? null
            : description!.trim(),
      },
    );
    return GroupModel.fromJson(json);
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await _client.delete(ApiEndpoints.groupDetail(groupId));
  }

  @override
  Future<List<GroupMemberModel>> getGroupMembers(String groupId) async {
    final json = await _client.get(ApiEndpoints.groupMembers(groupId));
    final items = json['data'] as List<dynamic>? ?? const [];
    return items
        .map(
          (e) => GroupMemberModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<GroupMemberModel> addMember({
    required String groupId,
    required String email,
    GroupRole role = GroupRole.member,
  }) async {
    final json = await _client.post(
      ApiEndpoints.groupMembers(groupId),
      body: {
        'email': email.trim(),
        'role': role.apiValue,
      },
    );
    return GroupMemberModel.fromJson(json);
  }

  @override
  Future<void> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    await _client.delete(
      ApiEndpoints.removeGroupMember(groupId, memberId),
    );
  }

  @override
  Future<List<UserModel>> searchAvailableUsers({
    required String groupId,
    String query = '',
  }) async {
    final trimmed = query.trim();
    final json = await _client.get(
      ApiEndpoints.groupAvailableUsers(groupId),
      queryParameters: trimmed.isEmpty ? null : {'query': trimmed},
    );
    final items = json['data'] as List<dynamic>? ?? const [];
    return items
        .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

