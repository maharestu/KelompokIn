import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

/// Halaman Keamanan & Ubah Password.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearErrors();
    });
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    auth.clearErrors();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await auth.changePassword(
      currentPassword: _currentController.text,
      newPassword: _newController.text,
      newPasswordConfirmation: _confirmController.text,
    );

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diperbarui.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Keamanan & Password'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            auth.clearErrors();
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
                  controller: _currentController,
                  label: 'Password Saat Ini',
                  hintText: 'Masukkan password saat ini',
                  prefixIcon: Icons.lock_outline_rounded,
                  isPassword: true,
                  validator: (v) =>
                      AppValidators.requiredField(v, 'Password saat ini'),
                  serverError: auth.fieldErrors['current_password'],
                  onChanged: (_) => auth.clearFieldError('current_password'),
                ),
                const SizedBox(height: 18),
                AppTextField(
                  controller: _newController,
                  label: 'Password Baru',
                  hintText: 'Minimal 6 karakter',
                  prefixIcon: Icons.lock_reset_rounded,
                  isPassword: true,
                  validator: (v) => AppValidators.password(v),
                  serverError: auth.fieldErrors['new_password'],
                  onChanged: (_) => auth.clearFieldError('new_password'),
                ),
                const SizedBox(height: 18),
                AppTextField(
                  controller: _confirmController,
                  label: 'Konfirmasi Password Baru',
                  hintText: 'Ulangi password baru',
                  prefixIcon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => AppValidators.confirmPassword(
                    v,
                    _newController.text,
                  ),
                  serverError: auth.fieldErrors['new_password_confirmation'],
                  onChanged: (_) =>
                      auth.clearFieldError('new_password_confirmation'),
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 28),
                AppButton(
                  label: 'Perbarui Password',
                  isLoading: auth.isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

