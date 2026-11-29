import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../models/group_model.dart';
import '../../providers/group_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/confirm_dialog.dart';

/// Form Buat Kelompok Baru & Edit Kelompok (khusus Pemilik Kelompok untuk Edit/Hapus).
class GroupFormScreen extends StatefulWidget {
  final String? groupId;

  const GroupFormScreen({super.key, this.groupId});

  bool get isEditMode => groupId != null;

  @override
  State<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends State<GroupFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  GroupModel? _editingGroup;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    if (widget.isEditMode) {
      final groupProvider = context.read<GroupProvider>();
      GroupModel? found;
      if (groupProvider.activeGroup?.id == widget.groupId) {
        found = groupProvider.activeGroup;
      } else {
        for (final g in groupProvider.groups) {
          if (g.id == widget.groupId) {
            found = g;
            break;
          }
        }
      }
      if (found != null) {
        _editingGroup = found;
        _nameController.text = found.name;
        _descriptionController.text = found.description ?? '';
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = context.read<GroupProvider>();
    provider.clearSubmitErrors();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (widget.isEditMode) {
      final updated = await provider.updateGroup(
        groupId: widget.groupId!,
        name: _nameController.text,
        description: _descriptionController.text,
      );
      if (!mounted) return;
      if (updated != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informasi kelompok berhasil diperbarui.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      } else if (provider.submitError != null && provider.fieldErrors.isEmpty) {
        _showError(provider.submitError!);
      }
    } else {
      final created = await provider.createGroup(
        name: _nameController.text,
        description: _descriptionController.text,
      );
      if (!mounted) return;
      if (created != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kelompok "${created.name}" berhasil dibuat.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pushReplacement(AppRoutes.groupDetailPath(created.id));
      } else if (provider.submitError != null && provider.fieldErrors.isEmpty) {
        _showError(provider.submitError!);
      }
    }
  }

  Future<void> _handleDelete() async {
    if (widget.groupId == null) return;
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Kelompok',
      message:
          'Menghapus kelompok "${_editingGroup?.name ?? ''}" akan menghapus seluruh tugas dan file di dalamnya. Aksi ini tidak dapat dibatalkan.',
      confirmLabel: 'Hapus Kelompok',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final provider = context.read<GroupProvider>();
    final ok = await provider.deleteGroup(widget.groupId!);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kelompok berhasil dihapus.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go(AppRoutes.home);
    } else if (provider.submitError != null) {
      _showError(provider.submitError!);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.isEditMode ? 'Edit Kelompok' : 'Buat Kelompok Baru',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            provider.clearSubmitErrors();
            context.pop();
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _nameController,
                  label: 'Nama Kelompok',
                  hintText: 'Contoh: Project PBM Kelompok 3',
                  prefixIcon: Icons.groups_outlined,
                  validator: (v) =>
                      AppValidators.minLength(v, 'Nama kelompok', 3),
                  serverError: provider.fieldErrors['name'],
                  onChanged: (_) => provider.clearFieldError('name'),
                ),
                const SizedBox(height: 18),
                AppTextField(
                  controller: _descriptionController,
                  label: 'Mata Kuliah / Deskripsi (Opsional)',
                  hintText:
                      'Tuliskan nama mata kuliah atau fokus proyek tim...',
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  serverError: provider.fieldErrors['description'],
                  onChanged: (_) => provider.clearFieldError('description'),
                ),
                const SizedBox(height: 28),
                AppButton(
                  label: widget.isEditMode
                      ? 'Simpan Perubahan'
                      : 'Buat Kelompok',
                  isLoading: provider.isSubmitting,
                  onPressed: _submit,
                ),
                if (widget.isEditMode) ...[
                  const SizedBox(height: 14),
                  AppButton(
                    label: 'Hapus Kelompok',
                    variant: AppButtonVariant.danger,
                    icon: Icons.delete_outline_rounded,
                    isLoading: provider.isSubmitting,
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
