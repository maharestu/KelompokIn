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

  String _searchQuery = '';
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const {};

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

  void reset() {
    _groupsState = const UiState.initial();
    _detailState = const UiState.initial();
    _membersState = const UiState.initial();
    _searchQuery = '';
    _isSubmitting = false;
    _submitError = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  void clearSubmitErrors() {
    if (_submitError != null || _fieldErrors.isNotEmpty) {
      _submitError = null;
      _fieldErrors = const {};
      notifyListeners();
    }
  }

  void clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      final updated = Map<String, String>.from(_fieldErrors)..remove(field);
      _fieldErrors = updated;
      notifyListeners();
    }
  }

  Future<void> loadGroups({String? searchQuery, bool silent = false}) async {
    if (searchQuery != null) {
      _searchQuery = searchQuery;
    }
    if (!silent) {
      _groupsState = UiState.loading(previousData: _groupsState.data);
      notifyListeners();
    }

    try {
      final result = await _groupRepository.getMyGroups(
        searchQuery: _searchQuery,
      );
      _groupsState =
          result.isEmpty ? UiState.empty(data: result) : UiState.success(result);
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
    notifyListeners();
  }

  Future<void> loadGroupDetail(String groupId, {bool silent = false}) async {
    if (!silent) {
      _detailState = const UiState.loading();
      _membersState = const UiState.loading();
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _groupRepository.getGroupById(groupId),
        _groupRepository.getGroupMembers(groupId),
      ]);
      final group = results[0] as GroupModel;
      final members = results[1] as List<GroupMemberModel>;

      _detailState = UiState.success(group);
      _membersState = members.isEmpty
          ? UiState.empty(data: members)
          : UiState.success(members);
    } on AppException catch (e) {
      _detailState = UiState.error(e.message);
      _membersState = UiState.error(e.message);
    } catch (_) {
      _detailState = const UiState.error('Gagal memuat detail kelompok.');
      _membersState = const UiState.error('Gagal memuat daftar anggota.');
    }
    notifyListeners();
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
      await loadGroups(silent: true);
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
      _detailState = UiState.success(updated);
      await loadGroups(silent: true);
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
      await loadGroups(silent: true);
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
      await _groupRepository.addMember(groupId: groupId, email: email);
      await loadGroupDetail(groupId, silent: true);
      await loadGroups(silent: true);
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
      await loadGroupDetail(groupId, silent: true);
      await loadGroups(silent: true);
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _setSubmitting(false);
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

  void _setSubmitting(bool loading) {
    _isSubmitting = loading;
    if (loading) {
      _submitError = null;
      _fieldErrors = const {};
    }
    notifyListeners();
  }
}

