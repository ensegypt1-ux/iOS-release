import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/auth_screen_shell.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_providers.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.token});

  final String? token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final token = widget.token?.trim();
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid reset token')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            token: token,
            newPassword: _password.text,
            locale: locale,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('passwordResetSuccess'))),
        );
        context.go('/auth/login');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return AuthScreenShell(
      title: s.t('resetPassword'),
      showBack: true,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            AppTextFormField(
              label: s.t('newPassword'),
              controller: _password,
              obscureText: _obscurePassword,
              required: true,
              autocorrect: false,
              enableSuggestions: false,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) => validateResetPassword(
                v,
                requiredMsg: s.t('passwordRequired'),
                minMsg: s.t('passwordMinLength'),
                patternMsg: s.t('passwordInvalid'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextFormField(
              label: s.t('confirmNewPassword'),
              controller: _confirm,
              obscureText: _obscureConfirm,
              required: true,
              autocorrect: false,
              enableSuggestions: false,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (v) {
                if (v != _password.text) {
                  return s.t('confirmPasswordInvalid');
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(
              label: s.t('resetPassword'),
              onPressed: _loading ? null : _submit,
              loading: _loading,
            ),
          ],
        ),
      ),
    );
  }
}
