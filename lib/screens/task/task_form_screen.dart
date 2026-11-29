import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/validators.dart';
import '../../models/group_member_model.dart';
import '../../models/task_model.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../../repositories/contracts/group_repository.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/confirm_dialog.dart';

/// Form Tambah & Edit Tugas sesuai desain Figma (`3:7590`) lengkap dengan:
/// - Pilihan Kelompok Tujuan (jika dibuka dari Tab Tugas global)
/// - Pilihan Penanggung Jawab (dari anggota kelompok)
/// - Date picker Deadline & pilihan Prioritas/Status
class TaskFormScreen extends StatefulWidget {
  final String? groupId;
  final String? taskId;

  const TaskFormScreen({
    super.key,
    this.groupId,
    this.taskId,
  });

  bool get isEditMode => taskId != null;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _deadlineController = TextEditingController();

  String? _selectedGroupId;
  String? _selectedAssigneeId;
  TaskPriority _selectedPriority = TaskPriority.medium;
  TaskStatus _selectedStatus = TaskStatus.todo;
  DateTime _selectedDueDate = DateTime.now().add(const Duration(days: 3));

  List<GroupMemberModel> _members = const [];
  bool _loadingInitial = true;
  TaskModel? _editingTask;

  @override
  void initState() {
    super.initState();
    _deadlineController.text = DateFormatter.formatFullDate(_selectedDueDate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initData();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _deadlineController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    final groupProvider = context.read<GroupProvider>();
    final taskProvider = context.read<TaskProvider>();
    taskProvider.clearSubmitErrors();

    if (groupProvider.groups.isEmpty) {
      await groupProvider.loadGroups(silent: true);
    }

    if (widget.isEditMode) {
      await taskProvider.loadTaskDetail(widget.taskId!, silent: true);
      final task = taskProvider.detailState.data;
      if (task != null) {
        _editingTask = task;
        _selectedGroupId = task.groupId;
        _selectedAssigneeId = task.assigneeId;
        _selectedPriority = task.priority;
        _selectedStatus = task.status;
        _selectedDueDate = task.dueDate;
        _titleController.text = task.title;
        _descriptionController.text = task.description ?? '';
        _deadlineController.text =
            DateFormatter.formatFullDate(task.dueDate);
      }
    } else {
      _selectedGroupId = widget.groupId ??
          (groupProvider.groups.isNotEmpty
              ? groupProvider.groups.first.id
              : null);
    }

    if (_selectedGroupId != null) {
      await _loadMembers(_selectedGroupId!);
    }

    if (mounted) {
      setState(() => _loadingInitial = false);
    }
  }

  Future<void> _loadMembers(String groupId) async {
    try {
      final members =
          await context.read<GroupRepository>().getGroupMembers(groupId);
      if (mounted) {
        setState(() {
          _members = members;
          if (_selectedAssigneeId != null &&
              !_members.any((m) => m.userId == _selectedAssigneeId)) {
            _selectedAssigneeId = null;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _members = const []);
    }
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final initial = _selectedDueDate.isBefore(DateTime(now.year - 1))
        ? now
        : _selectedDueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDueDate = picked;
        _deadlineController.text = DateFormatter.formatFullDate(picked);
      });
    }
  }

  Future<void> _submit() async {
    final taskProvider = context.read<TaskProvider>();
    final groupProvider = context.read<GroupProvider>();
    taskProvider.clearSubmitErrors();

    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedGroupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kelompok terlebih dahulu.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (widget.isEditMode) {
      final updated = await taskProvider.updateTask(
        taskId: widget.taskId!,
        title: _titleController.text,
        description: _descriptionController.text,
        assigneeId: _selectedAssigneeId,
        status: _selectedStatus,
        priority: _selectedPriority,
        dueDate: _selectedDueDate,
      );
      if (!mounted) return;
      if (updated != null) {
        await Future.wait([
          groupProvider.loadGroups(silent: true),
          if (groupProvider.activeGroup?.id == updated.groupId)
            groupProvider.loadGroupDetail(updated.groupId, silent: true),
        ]);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tugas berhasil diperbarui.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    } else {
      final created = await taskProvider.createTask(
        groupId: _selectedGroupId!,
        title: _titleController.text,
        description: _descriptionController.text,
        assigneeId: _selectedAssigneeId,
        priority: _selectedPriority,
        dueDate: _selectedDueDate,
      );
      if (!mounted) return;
      if (created != null) {
        await Future.wait([
          groupProvider.loadGroups(silent: true),
          if (groupProvider.activeGroup?.id == created.groupId)
            groupProvider.loadGroupDetail(created.groupId, silent: true),
        ]);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tugas baru berhasil ditambahkan.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    }
  }

  Future<void> _handleDelete() async {
    final task = _editingTask;
    if (task == null) return;

    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Tugas',
      message: 'Yakin ingin menghapus tugas "${task.title}"?',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final taskProvider = context.read<TaskProvider>();
    final groupProvider = context.read<GroupProvider>();
    final ok = await taskProvider.deleteTask(task);
    if (!mounted) return;

    if (ok) {
      await Future.wait([
        groupProvider.loadGroups(silent: true),
        if (groupProvider.activeGroup?.id == task.groupId)
          groupProvider.loadGroupDetail(task.groupId, silent: true),
      ]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tugas berhasil dihapus.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
      if (context.canPop()) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final groups = context.watch<GroupProvider>().groups;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Tugas' : 'Tambah Tugas'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            taskProvider.clearSubmitErrors();
            context.pop();
          },
        ),
      ),
      body: SafeArea(
        child: _loadingInitial
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.pagePadding),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!widget.isEditMode && widget.groupId == null) ...[
                        const Text(
                          'Kelompok Tujuan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedGroupId,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.groups_outlined, size: 20),
                          ),
                          items: groups
                              .map(
                                (g) => DropdownMenuItem(
                                  value: g.id,
                                  child: Text(g.name),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedGroupId = value);
                              _loadMembers(value);
                            }
                          },
                        ),
                        const SizedBox(height: 18),
                      ],
                      AppTextField(
                        controller: _titleController,
                        label: 'Judul Tugas',
                        hintText: 'Contoh: Implementasi Login API',
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Judul tugas'),
                        serverError: taskProvider.fieldErrors['title'],
                        onChanged: (_) => taskProvider.clearFieldError('title'),
                      ),
                      const SizedBox(height: 18),
                      AppTextField(
                        controller: _descriptionController,
                        label: 'Deskripsi (Opsional)',
                        hintText: 'Jelaskan detail pekerjaan yang harus diselesaikan...',
                        maxLines: 4,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Penanggung Jawab',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String?>(
                        initialValue: _selectedAssigneeId,
                        decoration: const InputDecoration(
                          prefixIcon:
                              Icon(Icons.person_outline_rounded, size: 20),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Belum ditentukan'),
                          ),
                          ..._members.map(
                            (m) => DropdownMenuItem<String?>(
                              value: m.userId,
                              child: Text(m.user?.fullName ?? m.userId),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedAssigneeId = value);
                        },
                      ),
                      const SizedBox(height: 18),
                      AppTextField(
                        controller: _deadlineController,
                        label: 'Deadline',
                        hintText: 'Pilih tanggal deadline',
                        prefixIcon: Icons.calendar_today_outlined,
                        readOnly: true,
                        onTap: _pickDeadline,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Prioritas',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<TaskPriority>(
                        initialValue: _selectedPriority,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.flag_outlined, size: 20),
                        ),
                        items: TaskPriority.values
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(p.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedPriority = value);
                          }
                        },
                      ),
                      if (widget.isEditMode) ...[
                        const SizedBox(height: 18),
                        const Text(
                          'Status Tugas',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<TaskStatus>(
                          initialValue: _selectedStatus,
                          decoration: const InputDecoration(
                            prefixIcon:
                                Icon(Icons.check_circle_outline, size: 20),
                          ),
                          items: TaskStatus.values
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedStatus = value);
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 28),
                      AppButton(
                        label: widget.isEditMode
                            ? 'Simpan Perubahan'
                            : 'Simpan Tugas',
                        isLoading: taskProvider.isSubmitting,
                        onPressed: _submit,
                      ),
                      if (widget.isEditMode) ...[
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Hapus Tugas',
                          variant: AppButtonVariant.danger,
                          icon: Icons.delete_outline_rounded,
                          isLoading: taskProvider.isSubmitting,
                          onPressed: _handleDelete,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

