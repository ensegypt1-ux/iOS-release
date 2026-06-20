import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/security/recaptcha_config.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/auth_form_field.dart';
import '../../../shared/widgets/auth_phone_field.dart';
import '../../../shared/widgets/auth_screen_shell.dart';
import '../../../shared/widgets/custom_recaptcha.dart';
import '../../../shared/widgets/ensmenu_logo.dart';
import '../../../shared/widgets/google_sign_in_button.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _restaurantName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _recaptchaController = RecaptchaGateController();
  String _phoneE164 = '';
  bool _validateOnChange = false;
  bool _recaptchaVerified = false;
  bool _submitting = false;

  @override
  void dispose() {
    _fullName.dispose();
    _restaurantName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _validateOnChange = true);
    if (!_formKey.currentState!.validate()) return;
    if (_submitting) return;

    setState(() => _submitting = true);

    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final repo = ref.read(authRepositoryProvider);

    if (kRecaptchaEnabled && !_recaptchaVerified) {
      final verified = await _recaptchaController.promptVerification();
      if (!verified) {
        if (mounted) setState(() => _submitting = false);
        return;
      }
      if (mounted) setState(() => _recaptchaVerified = true);
    }

    final emailOk = await repo.checkEmailAvailable(_email.text.trim());
    if (!emailOk) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('emailAlreadyInUse'))),
        );
      }
      return;
    }

    final phoneOk = await repo.checkPhoneAvailable(_phoneE164.trim());
    if (!phoneOk) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('phoneAlreadyInUse'))),
        );
      }
      return;
    }

    try {
      await ref.read(authControllerProvider.notifier).register(
            fullName: _fullName.text.trim(),
            restaurantName: _restaurantName.text.trim(),
            email: _email.text.trim(),
            phone: _phoneE164.trim(),
            password: _password.text,
            locale: locale,
            recaptchaToken: kRecaptchaEnabled
                ? _recaptchaController.verificationToken
                : null,
          );
      if (!mounted) return;
      final auth = ref.read(authControllerProvider);
      if (auth.status != AuthStatus.authenticated || auth.session == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('loginWithGoogleFailed'))),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('registerSuccess'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final repo = ref.watch(authRepositoryProvider);
    final authLoading =
        ref.watch(authControllerProvider.select((a) => a.isLoading));
    final loading = _submitting || authLoading;

    return AuthScreenShell(
      title: s.t('register'),
      subtitle: s.t('registerSubtitle'),
      logoSize: EnsmenuLogoSize.compact,
      dense: true,
      showBack: true,
      child: Form(
        key: _formKey,
        autovalidateMode: _validateOnChange
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthFormSection(
              title: s.t('registerSectionAccount'),
              children: [
                AuthFormField(
                  label: s.t('fullName'),
                  controller: _fullName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      validateRequired(v, s.t('fullNameRequired')),
                ),
                const AuthFormFieldGap(),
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
                AuthPhoneField(
                  label: s.t('phone'),
                  locale: locale,
                  phoneRequiredMsg: s.t('phoneRequired'),
                  phoneInvalidMsg: s.t('phoneInvalid'),
                  phoneAlreadyInUseMsg: s.t('phoneAlreadyInUse'),
                  checkingAvailabilityMsg: s.t('checkingAvailability'),
                  checkAvailable: repo.checkPhoneAvailable,
                  onChanged: (value) => _phoneE164 = value,
                ),
              ],
            ),
            const AuthFormSectionGap(),
            AuthFormSection(
              title: s.t('registerSectionBusiness'),
              children: [
                AuthFormField(
                  label: s.t('restaurantName'),
                  controller: _restaurantName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      validateRequired(v, s.t('restaurantNameRequired')),
                ),
              ],
            ),
            const AuthFormSectionGap(),
            AuthFormSection(
              title: s.t('registerSectionSecurity'),
              children: [
                AuthPasswordField(
                  label: s.t('password'),
                  controller: _password,
                  validator: (v) => validatePassword(
                    v,
                    requiredMsg: s.t('passwordRequired'),
                    minMsg: s.t('passwordMinLength'),
                  ),
                ),
                const AuthFormFieldGap(),
                AuthPasswordField(
                  label: s.t('confirmPassword'),
                  controller: _confirmPassword,
                  textInputAction: TextInputAction.done,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return s.t('passwordRequired');
                    }
                    if (v != _password.text) {
                      return s.t('confirmPasswordInvalid');
                    }
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (kRecaptchaEnabled)
              CustomRecaptcha(
                controller: _recaptchaController,
                locale: locale,
                onVerifiedChange: (verified) {
                  setState(() => _recaptchaVerified = verified);
                },
              ),
            if (kRecaptchaEnabled) const SizedBox(height: 12),
            AppPrimaryButton(
              label: s.t('register'),
              onPressed: loading ? null : _submit,
              loading: loading,
            ),
            GoogleSignInButton(disabled: loading),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  s.t('registerHasAccount'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                ),
                TextButton(
                  onPressed: loading ? null : () => context.pop(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    s.t('login'),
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
