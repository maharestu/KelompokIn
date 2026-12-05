import 'package:flutter/foundation.dart';
import '../core/errors/app_exception.dart';
import '../core/state/ui_state.dart';
import '../models/group_member_model.dart';
import '../models/group_model.dart';
import '../models/user_model.dart';
import '../repositories/contracts/group_repository.dart';

/// Controller manajemen kelompok & anggota (`groups`, `group_members`).
class GroupProvider extends ChangeNotifier {
  final GroupRepository _groupRepository;

  GroupProvider(this._groupRepository);

  UiState<List<GroupModel>> _groupsState = const UiState.initial();
  UiState<GroupModel> _detailState = const UiState.initial();
  UiState<List<GroupMemberModel>> _membersState = const UiState.initial();

  String? _activeGroupId;
  String _searchQuery = '';
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const {};
  bool _disposed = false;
  Future<void>? _inFlightGroupsLoad;
  String? _inFlightGroupsQuery;

  UiState<List<GroupModel>> get groupsState => _groupsState;
  UiState<GroupModel> get detailState => _detailState;
  UiState<List<GroupMemberModel>> get membersState => _membersState;
  List<GroupModel> get groups => _groupsState.data ?? const [];
  GroupModel? get activeGroup => _detailState.data;
  List<GroupMemberModel> get activeMembers => _membersState.data ?? const [];
  String get searchQuery => _searchQuery;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;
  Map<String, String> get fieldErrors => _fieldErrors;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void reset() {
    _groupsState = const UiState.initial();
    _detailState = const UiState.initial();
    _membersState = const UiState.initial();
    _activeGroupId = null;
    _searchQuery = '';
    _isSubmitting = false;
    _submitError = null;
    _fieldErrors = const {};
    _inFlightGroupsLoad = null;
    _inFlightGroupsQuery = null;
    _notify();
  }

  void clearSubmitErrors() {
    if (_submitError != null || _fieldErrors.isNotEmpty) {
      _submitError = null;
      _fieldErrors = const {};
      _notify();
    }
  }

  void clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      final updated = Map<String, String>.from(_fieldErrors)..remove(field);
      _fieldErrors = updated;
      _notify();
    }
  }

  Future<void> loadGroups({
    String? searchQuery,
    bool silent = false,
    bool force = false,
  }) {
    if (searchQuery != null) {
      _searchQuery = searchQuery;
    }

    if (!force &&
        _inFlightGroupsLoad != null &&
        _inFlightGroupsQuery == _searchQuery) {
      return _inFlightGroupsLoad!;
    }

    final querySnapshot = _searchQuery;
    final future = _performLoadGroups(query: querySnapshot, silent: silent);
    _inFlightGroupsLoad = future;
    _inFlightGroupsQuery = querySnapshot;
    future.whenComplete(() {
      if (_inFlightGroupsLoad == future) {
        _inFlightGroupsLoad = null;
        _inFlightGroupsQuery = null;
      }
    });
    return future;
  }

  Future<void> _performLoadGroups({
    required String query,
    required bool silent,
  }) async {
    if (!silent) {
      _groupsState = UiState.loading(previousData: _groupsState.data);
      _notify();
    }

    try {
      final result = await _groupRepository.getMyGroups(searchQuery: query);
      _groupsState = _toListState(result);
    } on AppException catch (e) {
      _groupsState = UiState.error(
        e.message,
        previousData: _groupsState.data,
      );
    } catch (_) {
      _groupsState = UiState.error(
        'Gagal memuat daftar kelompok.',
        previousData: _groupsState.data,
      );
    }
    _notify();
  }

  Future<void> loadGroupDetail(String groupId, {bool silent = false}) async {
    _activeGroupId = groupId;
    if (!silent) {
      _detailState = const UiState.loading();
      _membersState = const UiState.loading();
      _notify();
    }

    try {
      final results = await Future.wait([
        _groupRepository.getGroupById(groupId),
        _groupRepository.getGroupMembers(groupId),
      ]);
      final group = results[0] as GroupModel;
      final members = results[1] as List<GroupMemberModel>;

      if (_activeGroupId == groupId) {
        _detailState = UiState.success(group);
        _membersState = _toMembersState(members);
      }
    } on AppException catch (e) {
      if (_activeGroupId == groupId) {
        _detailState = UiState.error(e.message);
        _membersState = UiState.error(e.message);
      }
    } catch (_) {
      if (_activeGroupId == groupId) {
        _detailState = const UiState.error('Gagal memuat detail kelompok.');
        _membersState = const UiState.error('Gagal memuat daftar anggota.');
      }
    }
    _notify();
  }

  Future<GroupModel?> createGroup({
    required String name,
    String? description,
  }) async {
    _setSubmitting(true);
    try {
      final created = await _groupRepository.createGroup(
        name: name,
        description: description,
      );
      final existing = _groupsState.data;
      if (existing != null) {
        _groupsState = _toListState([created, ...existing]);
      } else {
        _groupsState = UiState.success([created]);
      }
      return created;
    } on ValidationException catch (e) {
      _submitError = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return null;
    } on AppException catch (e) {
      _submitError = e.message;
      return null;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<GroupModel?> updateGroup({
    required String groupId,
    required String name,
    String? description,
  }) async {
    _setSubmitting(true);
    try {
      final updated = await _groupRepository.updateGroup(
        groupId: groupId,
        name: name,
        description: description,
      );
      if (_activeGroupId == groupId || _detailState.data?.id == groupId) {
        _detailState = UiState.success(updated);
      }
      _replaceGroupInList(updated);
      return updated;
    } on ValidationException catch (e) {
      _submitError = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return null;
    } on AppException catch (e) {
      _submitError = e.message;
      return null;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> deleteGroup(String groupId) async {
    _setSubmitting(true);
    try {
      await _groupRepository.deleteGroup(groupId);
      if (_detailState.data?.id == groupId) {
        _detailState = const UiState.initial();
        _membersState = const UiState.initial();
      }
      if (_groupsState.hasData) {
        _groupsState = _toListState(
          _groupsState.data!.where((g) => g.id != groupId).toList(),
        );
      }
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> addMember({
    required String groupId,
    required String email,
  }) async {
    _setSubmitting(true);
    try {
      final member = await _groupRepository.addMember(
        groupId: groupId,
        email: email,
      );
      if (_activeGroupId == groupId && _membersState.data != null) {
        final updatedMembers = List<GroupMemberModel>.from(_membersState.data!)
          ..removeWhere((m) => m.id == member.id || m.userId == member.userId)
          ..add(member);
        updatedMembers.sort((a, b) {
          if (a.isOwner && !b.isOwner) return -1;
          if (!a.isOwner && b.isOwner) return 1;
          return (a.user?.fullName ?? '').compareTo(b.user?.fullName ?? '');
        });
        _membersState = _toMembersState(updatedMembers);
      }
      adjustGroupCounts(groupId, membersDelta: 1, notify: false);
      return true;
    } on ValidationException catch (e) {
      _submitError = e.message;
      _fieldErrors = e.toSingleErrorMap();
      return false;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<bool> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    _setSubmitting(true);
    try {
      await _groupRepository.removeMember(
        groupId: groupId,
        memberId: memberId,
      );
      if (_activeGroupId == groupId && _membersState.data != null) {
        final updatedMembers = _membersState.data!
            .where((m) => m.id != memberId)
            .toList();
        _membersState = _toMembersState(updatedMembers);
      }
      adjustGroupCounts(groupId, membersDelta: -1, notify: false);
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
    }
  }

  /// Menyesuaikan ringkasan jumlah anggota/tugas kelompok di cache lokal tanpa
  /// perlu me-fetch ulang seluruh daftar kelompok.
  void adjustGroupCounts(
    String groupId, {
    int membersDelta = 0,
    int tasksDelta = 0,
    int completedTasksDelta = 0,
    bool notify = true,
  }) {
    if (membersDelta == 0 && tasksDelta == 0 && completedTasksDelta == 0) {
      return;
    }

    GroupModel applyDelta(GroupModel g) {
      final nextMembers = (g.membersCount + membersDelta).clamp(0, 1 << 30);
      final nextTasks = (g.tasksCount + tasksDelta).clamp(0, 1 << 30);
      final nextCompleted = (g.completedTasksCount + completedTasksDelta)
          .clamp(0, nextTasks);
      return g.copyWith(
        membersCount: nextMembers,
        tasksCount: nextTasks,
        completedTasksCount: nextCompleted,
      );
    }

    var changed = false;
    if (_groupsState.hasData) {
      final list = _groupsState.data!;
      final idx = list.indexWhere((g) => g.id == groupId);
      if (idx != -1) {
        final updated = List<GroupModel>.from(list);
        updated[idx] = applyDelta(updated[idx]);
        _groupsState = _toListState(updated);
        changed = true;
      }
    }

    final detail = _detailState.data;
    if (detail != null && detail.id == groupId) {
      _detailState = UiState.success(applyDelta(detail));
      changed = true;
    }

    if (changed && notify) {
      _notify();
    }
  }

  Future<List<UserModel>> searchAvailableUsers({
    required String groupId,
    String query = '',
  }) {
    return _groupRepository.searchAvailableUsers(
      groupId: groupId,
      query: query,
    );
  }

  void _replaceGroupInList(GroupModel group) {
    final existing = _groupsState.data;
    if (existing == null) return;
    final idx = existing.indexWhere((g) => g.id == group.id);
    if (idx == -1) return;
    final updated = List<GroupModel>.from(existing);
    updated[idx] = group;
    _groupsState = _toListState(updated);
  }

  UiState<List<GroupModel>> _toListState(List<GroupModel> list) {
    return list.isEmpty ? UiState.empty(data: list) : UiState.success(list);
  }

  UiState<List<GroupMemberModel>> _toMembersState(List<GroupMemberModel> list) {
    return list.isEmpty ? UiState.empty(data: list) : UiState.success(list);
  }

  void _setSubmitting(bool loading) {
    _isSubmitting = loading;
    if (loading) {
      _submitError = null;
      _fieldErrors = const {};
    }
    _notify();
  }
}

