import 'user_model.dart';

enum GroupRole {
  owner('owner', 'Pemilik Kelompok'),
  member('member', 'Anggota');

  final String apiValue;
  final String label;

  const GroupRole(this.apiValue, this.label);

  static GroupRole fromApi(String? value) {
    return GroupRole.values.firstWhere(
      (role) => role.apiValue == value,
      orElse: () => GroupRole.member,
    );
  }
}

/// Entitas `group_members` sesuai ERD dan konvensi JSON `snake_case` Laravel.
class GroupMemberModel {
  final String id;
  final String groupId;
  final String userId;
  final GroupRole role;
  final DateTime? joinedAt;
  final UserModel? user;

  const GroupMemberModel({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.role,
    this.joinedAt,
    this.user,
  });

  bool get isOwner => role == GroupRole.owner;

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      id: json['id'].toString(),
      groupId: json['group_id'].toString(),
      userId: json['user_id'].toString(),
      role: GroupRole.fromApi(json['role'] as String?),
      joinedAt: json['joined_at'] != null
          ? DateTime.tryParse(json['joined_at'].toString())
          : null,
      user: json['user'] is Map<String, dynamic>
          ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'group_id': groupId,
      'user_id': userId,
      'role': role.apiValue,
      'joined_at': joinedAt?.toIso8601String(),
      if (user != null) 'user': user!.toJson(),
    };
  }

  GroupMemberModel copyWith({
    String? id,
    String? groupId,
    String? userId,
    GroupRole? role,
    DateTime? joinedAt,
    UserModel? user,
  }) {
    return GroupMemberModel(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      user: user ?? this.user,
    );
  }
}

