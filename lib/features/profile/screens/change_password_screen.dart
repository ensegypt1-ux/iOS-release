import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _submitting = false;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final s = AppStrings(ref.read(localeProvider));
    setState(() => _submitting = true);
    try {
      await ref.read(authRepositoryProvider).changePassword(
            currentPassword: _currentPassword.text,
            newPassword: _newPassword.text,
          );
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('changePasswordSuccess'));
      context.pop();
    } catch (e) {
      if (mounted) EnsmenuNotification.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return FormScreenScaffold(
      title: s.t('changePasswordTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      saveLabel: s.t('changePasswordAction'),
      onSave: _submitting ? null : _submit,
      saveLoading: _submitting,
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormSectionCard(
              title: s.t('changePasswordTitle'),
              subtitle: s.t('changePasswordSubtitle'),
              leadingIcon: Icons.lock_outline_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextFormField(
                    label: s.t('currentPasswordLabel'),
                    controller: _currentPassword,
                    obscureText: _obscureCurrent,
                    required: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => setState(
                        () => _obscureCurrent = !_obscureCurrent,
                      ),
                    ),
                    validator: (v) =>
                        validateRequired(v, s.t('currentPasswordLabel')),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFormField(
                    label: s.t('newPassword'),
                    controller: _newPassword,
                    obscureText: _obscureNew,
                    required: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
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
                    controller: _confirmPassword,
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
                      onPressed: () => setState(
                        () => _obscureConfirm = !_obscureConfirm,
                      ),
                    ),
                    validator: (v) {
                      if (v != _newPassword.text) {
                        return s.t('confirmPasswordInvalid');
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
