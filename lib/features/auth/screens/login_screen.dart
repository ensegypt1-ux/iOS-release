import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/env.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/security/recaptcha_config.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/auth_form_field.dart';
import '../../../shared/widgets/auth_screen_shell.dart';
import '../../../shared/widgets/custom_recaptcha.dart';
import '../../../shared/widgets/ensmenu_logo.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/google_sign_in_button.dart';
import '../../../shared/widgets/apple_sign_in_button.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _recaptchaController = RecaptchaGateController();
  bool _recaptchaVerified = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _openResetPassword() async {
    final uri = Uri.parse(kWebResetPasswordUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (kRecaptchaEnabled && !_recaptchaVerified) {
      final verified = await _recaptchaController.promptVerification();
      if (!verified) return;
      if (mounted) setState(() => _recaptchaVerified = true);
    }

    final s = AppStrings(ref.read(localeProvider));
    final recaptchaToken = kRecaptchaEnabled
        ? _recaptchaController.verificationToken
        : null;
    try {
      await ref.read(authControllerProvider.notifier).login(
            _email.text.trim(),
            _password.text,
            recaptchaToken: recaptchaToken,
          );
      if (!mounted) return;
      final auth = ref.read(authControllerProvider);
      if (auth.status != AuthStatus.authenticated || auth.session == null) {
        EnsmenuNotification.error(context, s.t('loginWithGoogleFailed'));
        return;
      }
      EnsmenuNotification.success(context, s.t('loginSuccess'));
    } catch (e) {
      if (kRecaptchaEnabled) {
        _recaptchaController.reset();
        if (mounted) setState(() => _recaptchaVerified = false);
      }
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final loading = ref.watch(authControllerProvider.select((a) => a.isLoading));

    return AuthScreenShell(
      title: s.t('login'),
      subtitle: s.t('loginSubtitle'),
      logoSize: EnsmenuLogoSize.compact,
      dense: true,
      showBrandFooter: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthFormSection(
              title: s.t('loginSectionCredentials'),
              children: [
                AuthFormField(
                  label: s.t('email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  validator: (v) => validateEmail(
                    v,
                    requiredMsg: s.t('emailRequired'),
                    invalidMsg: s.t('emailInvalid'),
                  ),
                ),
                const AuthFormFieldGap(),
                AuthPasswordField(
                  label: s.t('password'),
                  controller: _password,
                  textInputAction: TextInputAction.done,
                  validator: (v) => validatePassword(
                    v,
                    requiredMsg: s.t('passwordRequired'),
                    minMsg: s.t('passwordMinLength'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: loading ? null : _openResetPassword,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  s.t('forgotPassword'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentPurple,
                  ),
                ),
              ),
            ),
            if (kRecaptchaEnabled)
              CustomRecaptcha(
                controller: _recaptchaController,
                locale: locale,
                silent: true,
                onVerifiedChange: (verified) {
                  setState(() => _recaptchaVerified = verified);
                },
              ),
            const SizedBox(height: 12),
            AppPrimaryButton(
              label: s.t('login'),
              onPressed: loading ? null : _submit,
              loading: loading,
            ),
            GoogleSignInButton(disabled: loading),
            AppleSignInButton(disabled: loading),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  s.t('loginNoAccount'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                ),
                TextButton(
                  onPressed: loading ? null : () => context.push('/auth/register'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    s.t('register'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentPurple,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
