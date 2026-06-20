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

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(
            email: _email.text.trim(),
            locale: locale,
          );
      setState(() => _sent = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('resetLinkSent'))),
        );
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
      title: s.t('forgotPassword'),
      showBack: true,
      child: _sent
          ? Text(
              s.t('resetLinkSent'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            )
          : Form(
              key: _formKey,
              child: Column(
                children: [
                  AppTextFormField(
                    label: s.t('email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    required: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: (v) => validateEmail(
                      v,
                      requiredMsg: s.t('emailRequired'),
                      invalidMsg: s.t('emailInvalid'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: s.t('sendResetLink'),
                    onPressed: _loading ? null : _submit,
                    loading: _loading,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSecondaryButton(
                    label: s.t('login'),
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),
    );
  }
}
