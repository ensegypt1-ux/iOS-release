import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/owner_auth_method.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/auth/utils/owner_logout.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _confirmChecked = false;
  bool _submitting = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  OwnerAuthMethod get _authMethod =>
      ref.read(authControllerProvider).session?.authMethod ??
      OwnerAuthMethod.email;

  bool get _requiresPassword => _authMethod == OwnerAuthMethod.email;

  Future<void> _submit() async {
    if (!_confirmChecked || _submitting) return;
    if (_requiresPassword && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final s = AppStrings(ref.read(localeProvider));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('deleteAccountTitle')),
        content: Text(s.t('deleteAccountConfirmMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _submitting = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      if (_requiresPassword) {
        await repo.deleteAccount(password: _password.text);
      } else if (_authMethod == OwnerAuthMethod.google) {
        // Re-auth with Google so the API can verify ownership without a password.
        final credentials = await ref.read(googleAuthServiceProvider).signIn();
        final idToken = credentials.idToken?.trim();
        if (idToken == null || idToken.isEmpty) {
          throw ApiException(message: s.t('deleteAccountGoogleReauthFailed'));
        }
        await repo.deleteAccount(googleIdToken: idToken);
      } else {
        throw ApiException(message: s.t('deleteAccountUnsupportedMethod'));
      }
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('deleteAccountSuccess'));
      await performOwnerLogout(ref, context: context);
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
    final requiresPassword = _requiresPassword;

    return FormScreenScaffold(
      title: s.t('deleteAccountTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      saveLabel: s.t('deleteAccountAction'),
      onSave: (!_confirmChecked || _submitting) ? null : _submit,
      saveLoading: _submitting,
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.t('deleteAccountWarning'),
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('deleteAccountTitle'),
              subtitle: s.t(
                requiresPassword
                    ? 'deleteAccountSubtitle'
                    : 'deleteAccountGoogleSubtitle',
              ),
              leadingIcon: Icons.person_remove_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (requiresPassword) ...[
                    AppTextFormField(
                      label: s.t('passwordLabel'),
                      controller: _password,
                      obscureText: _obscure,
                      required: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                      validator: (v) =>
                          validateRequired(v, s.t('passwordLabel')),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  CheckboxListTile(
                    value: _confirmChecked,
                    onChanged: (v) =>
                        setState(() => _confirmChecked = v ?? false),
                    title: Text(
                      s.t('deleteAccountCheckboxLabel'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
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
