import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/auth_screen_shell.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_providers.dart';

class ProfileGateScreen extends ConsumerStatefulWidget {
  const ProfileGateScreen({super.key});

  @override
  ConsumerState<ProfileGateScreen> createState() => _ProfileGateScreenState();
}

class _ProfileGateScreenState extends ConsumerState<ProfileGateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _restaurantName = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    if (user?.phoneNumber?.trim().isNotEmpty ?? false) {
      _phone.text = user!.phoneNumber!.trim();
    }
    if (user?.restaurantName?.trim().isNotEmpty ?? false) {
      _restaurantName.text = user!.restaurantName!.trim();
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    _restaurantName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(authControllerProvider).user!;
    final s = AppStrings(ref.read(localeProvider));
    final needsPhone = user.phoneNumber?.trim().isEmpty ?? true;
    final needsRestaurant = user.restaurantName?.trim().isEmpty ?? true;

    if (needsPhone) {
      final ok = await ref
          .read(authRepositoryProvider)
          .checkPhoneAvailable(_phone.text.trim());
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.t('phoneAlreadyInUse'))),
          );
        }
        return;
      }
    }

    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).completeProfile(
            phoneNumber: needsPhone ? _phone.text.trim() : null,
            restaurantName:
                needsRestaurant ? _restaurantName.text.trim() : null,
          );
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
    final user = ref.watch(authControllerProvider.select((a) => a.user));
    final needsPhone = user?.phoneNumber?.trim().isEmpty ?? true;
    final needsRestaurant = user?.restaurantName?.trim().isEmpty ?? true;

    return AuthScreenShell(
      title: s.t('profileGateTitle'),
      subtitle: s.t('profileGateSubtitle'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (needsRestaurant) ...[
              AppTextFormField(
                label: s.t('restaurantName'),
                controller: _restaurantName,
                required: true,
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    validateRequired(v, s.t('restaurantNameRequired')),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (needsPhone)
              AppTextFormField(
                label: s.t('phone'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                required: true,
                validator: (v) => validatePhone(
                  v,
                  requiredMsg: s.t('phoneRequired'),
                  invalidMsg: s.t('phoneInvalid'),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(
              label: s.t('continue'),
              onPressed: _loading ? null : _submit,
              loading: _loading,
            ),
          ],
        ),
      ),
    );
  }
}
