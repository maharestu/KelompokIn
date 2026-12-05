import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../models/user_model.dart';
import '../../providers/group_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/user_avatar.dart';

/// BottomSheet untuk menambah anggota ke kelompok (khusus Pemilik Kelompok).
class ManageMembersSheet extends StatefulWidget {
  final String groupId;

  const ManageMembersSheet({
    super.key,
    required this.groupId,
  });

  static Future<void> show(BuildContext context, {required String groupId}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ManageMembersSheet(groupId: groupId),
    );
  }

  @override
  State<ManageMembersSheet> createState() => _ManageMembersSheetState();
}

class _ManageMembersSheetState extends State<ManageMembersSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  List<UserModel> _suggestions = const [];
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<GroupProvider>().clearSubmitErrors();
        _loadSuggestions('');
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions(String query) async {
    final users = await context.read<GroupProvider>().searchAvailableUsers(
          groupId: widget.groupId,
          query: query,
        );
    if (mounted) {
      setState(() => _suggestions = users);
    }
  }

  Future<void> _submit([String? presetEmail]) async {
    final provider = context.read<GroupProvider>();
    provider.clearSubmitErrors();

    if (presetEmail != null) {
      _emailController.text = presetEmail;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await provider.addMember(
      groupId: widget.groupId,
      email: _emailController.text,
    );

    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anggota berhasil ditambahkan ke kelompok.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (provider.submitError != null && provider.fieldErrors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.submitError!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupProvider>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.lg,
        AppSpacing.pagePadding,
        bottomInset + AppSpacing.xxl,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tambah Anggota Kelompok',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Masukkan email mahasiswa yang terdaftar di KelompokIn.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              AppTextField(
                controller: _emailController,
                label: 'Email Mahasiswa',
                hintText: 'contoh: rizky@email.com',
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                validator: AppValidators.email,
                serverError: provider.fieldErrors['email'],
                onChanged: (v) {
                  provider.clearFieldError('email');
                  _searchDebounce?.cancel();
                  _searchDebounce = Timer(
                    const Duration(milliseconds: 350),
                    () {
                      if (mounted) _loadSuggestions(v);
                    },
                  );
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_suggestions.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Mahasiswa Tersedia',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ..._suggestions.take(4).map(
                      (user) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: UserAvatar(
                          name: user.fullName,
                          seedId: user.id,
                          size: 38,
                        ),
                        title: Text(
                          user.fullName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          user.email,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        trailing: TextButton(
                          onPressed: provider.isSubmitting
                              ? null
                              : () => _submit(user.email),
                          child: const Text('Pilih'),
                        ),
                        onTap: provider.isSubmitting
                            ? null
                            : () => _submit(user.email),
                      ),
                    ),
              ],
              const SizedBox(height: 18),
              AppButton(
                label: 'Tambahkan Anggota',
                isLoading: provider.isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

