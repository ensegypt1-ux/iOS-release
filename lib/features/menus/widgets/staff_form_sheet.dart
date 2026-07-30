import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/menu/staff_form_validation.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/mutation_payload.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../data/account_staff_repository.dart';
import '../data/staff_repository.dart';
import '../data/staff_roles_repository.dart';

/// [menus] is the account's full menu list — the grant picker source.
Future<bool?> showStaffFormSheet(
  BuildContext context, {
  required List<MenuModel> menus,
  MenuStaffMember? member,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pageBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => StaffFormSheet(menus: menus, member: member),
  );
}

enum _PasswordStrength { none, weak, fair, good, strong }

_PasswordStrength _evaluatePasswordStrength(String password) {
  final p = password.trim();
  if (p.isEmpty) return _PasswordStrength.none;
  var score = 0;
  if (p.length >= 6) score++;
  if (p.length >= 10) score++;
  if (RegExp(r'[A-Z]').hasMatch(p)) score++;
  if (RegExp(r'[0-9]').hasMatch(p)) score++;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
  if (score <= 1) return _PasswordStrength.weak;
  if (score <= 2) return _PasswordStrength.fair;
  if (score <= 3) return _PasswordStrength.good;
  return _PasswordStrength.strong;
}

class StaffFormSheet extends ConsumerStatefulWidget {
  const StaffFormSheet({super.key, required this.menus, this.member});

  final List<MenuModel> menus;
  final MenuStaffMember? member;

  @override
  ConsumerState<StaffFormSheet> createState() => _StaffFormSheetState();
}

class _StaffFormSheetState extends ConsumerState<StaffFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameFieldKey = GlobalKey<FormFieldState<String>>();
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  final _passwordFieldKey = GlobalKey<FormFieldState<String>>();
  final _confirmPasswordFieldKey = GlobalKey<FormFieldState<String>>();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _password;
  late final TextEditingController _confirmPassword;
  int? _roleId;
  late final Set<int> _selectedMenuIds;
  late final List<int> _initialMenuIds;

  /// Set when the owner tries to remove the only remaining grant.
  bool _lastMenuBlocked = false;
  late bool _isActive;
  bool _saving = false;
  bool _saveSuccess = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  List<StaffRole> _roles = const [];
  bool _loadingRoles = true;
  String? _rolesError;
  Map<String, dynamic>? _originalPayload;

  bool get _isEdit => widget.member != null;

  bool get _emailRequired => staffFormEmailRequired();

  bool get _passwordRequired => staffFormPasswordRequired(isEdit: _isEdit);

  StaffFormValidationMessages _messages(AppStrings s) {
    return StaffFormValidationMessages(
      nameRequired: s.t('staffNameRequired'),
      nameMax: s.t('staffNameMax'),
      emailRequired: s.t('emailRequired'),
      emailInvalid: s.t('staffEmailInvalid'),
      passwordRequired: s.t('passwordRequired'),
      passwordMin: s.t('staffPasswordMin'),
      passwordMax: s.t('staffPasswordMax'),
      passwordMismatch: s.t('staffPasswordMismatch'),
      confirmWithoutPassword: s.t('staffConfirmWithoutPassword'),
      confirmRequired: s.t('staffConfirmRequired'),
      menuIdsRequired: s.t('staffMenusRequired'),
    );
  }

  bool _canSubmit(AppStrings s) {
    if (_saving || _saveSuccess) return false;
    return isStaffFormValid(
      messages: _messages(s),
      roleId: _roleId,
      isEdit: _isEdit,
      name: _name.text,
      email: _email.text,
      password: _password.text,
      confirmPassword: _confirmPassword.text,
      menuIds: _selectedMenuIds,
    );
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.member?.name ?? '');
    _email = TextEditingController(text: widget.member?.email ?? '');
    _password = TextEditingController();
    _confirmPassword = TextEditingController();
    _roleId = widget.member?.roleId;
    _isActive = widget.member?.isActive ?? true;
    _initialMenuIds = List<int>.unmodifiable(
      widget.member?.menuIds ?? const <int>[],
    );
    _selectedMenuIds = {..._initialMenuIds};
    if (!_isEdit && widget.menus.length == 1) {
      _selectedMenuIds.add(widget.menus.first.id);
    }
    if (_isEdit) {
      _originalPayload = buildStaffPayload(
        name: widget.member!.name,
        isActive: widget.member!.isActive,
        roleId: widget.member!.roleId,
        menuIds: _initialMenuIds,
        email: widget.member!.email,
      );
    }
    attachLiveFormListeners([
      _name,
      _email,
      _password,
      _confirmPassword,
    ], _onFormChanged);
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    setState(() {
      _loadingRoles = true;
      _rolesError = null;
    });
    try {
      final roles = await ref.read(staffRolesRepositoryProvider).fetchRoles();
      if (!mounted) return;
      setState(() {
        _roles = roles;
        _loadingRoles = false;
        if (_roleId == null && roles.length == 1) {
          _roleId = roles.first.id;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingRoles = false;
          _rolesError = e.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    detachLiveFormListeners([
      _name,
      _email,
      _password,
      _confirmPassword,
    ], _onFormChanged);
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _focusFirstInvalidField() {
    final targets = [
      (_nameFieldKey, _nameFocus),
      (_emailFieldKey, _emailFocus),
      (_passwordFieldKey, _passwordFocus),
      (_confirmPasswordFieldKey, _confirmFocus),
    ];
    for (final (fieldKey, focusNode) in targets) {
      final field = fieldKey.currentState;
      if (field != null && field.hasError) {
        focusNode.requestFocus();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Scrollable.ensureVisible(
            field.context,
            alignment: 0.12,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        });
        return;
      }
    }
  }

  Future<void> _save() async {
    if (_saving || _saveSuccess) return;

    final s = AppStrings(ref.read(localeProvider));
    if (!_canSubmit(s)) {
      final form = _formKey.currentState;
      if (form == null) return;
      if (!form.validate()) {
        setState(() {});
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusFirstInvalidField();
        });
      }
      return;
    }

    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _saving = true);
    try {
      final payload = buildStaffPayload(
        name: _name.text,
        isActive: _isActive,
        roleId: _roleId,
        menuIds: _selectedMenuIds,
        email: _email.text,
        password: _password.text,
      );
      final repo = ref.read(accountStaffRepositoryProvider);
      if (_isEdit) {
        if (mutationPayloadEquals(payload, _originalPayload)) {
          if (!mounted) return;
          setState(() {
            _saving = false;
            _saveSuccess = true;
          });
          await Future<void>.delayed(const Duration(milliseconds: 520));
          if (mounted) Navigator.of(context).pop(true);
          return;
        }
        await repo.updateStaff(
          widget.member!.id,
          body: payload,
          previousMenuIds: _initialMenuIds,
        );
      } else {
        await repo.createStaff(body: payload);
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveSuccess = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _openManageRoles() async {
    Navigator.of(context).pop(false);
    context.push('/staff/roles');
  }

  void _toggleMenu(int menuId, bool selected) {
    setState(() {
      if (selected) {
        _selectedMenuIds.add(menuId);
        _lastMenuBlocked = false;
        return;
      }
      // Upstream rejects an empty grant set, so keep the last menu selected.
      if (_selectedMenuIds.length <= 1) {
        _lastMenuBlocked = true;
        return;
      }
      _selectedMenuIds.remove(menuId);
      _lastMenuBlocked = false;
    });
  }

  Widget _buildMenuPicker(BuildContext context, AppStrings s, String locale) {
    if (widget.menus.isEmpty) {
      return Text(
        s.t('staffNoMenusAvailable'),
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final menu in widget.menus)
          CheckboxListTile(
            value: _selectedMenuIds.contains(menu.id),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              menu.localizedName(locale),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              menu.slug,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textSubtle),
            ),
            onChanged: _saving || _saveSuccess
                ? null
                : (value) => _toggleMenu(menu.id, value == true),
          ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          s
              .t('staffMenusSelectedCount')
              .replaceAll('{count}', '${_selectedMenuIds.length}')
              .replaceAll('{total}', '${widget.menus.length}'),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        if (_lastMenuBlocked) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            s.t('staffMenusLastOneBlocked'),
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.error,
              height: 1.35,
            ),
          ),
        ] else if (_selectedMenuIds.isEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            s.t('staffMenusRequired'),
            style: const TextStyle(fontSize: 11.5, color: AppColors.error),
          ),
        ],
      ],
    );
  }

  Widget _buildRolePicker(BuildContext context, AppStrings s, String locale) {
    if (_loadingRoles) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_rolesError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _rolesError!,
            style: const TextStyle(fontSize: 12, color: AppColors.error),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(label: s.t('retry'), onPressed: _loadRoles),
        ],
      );
    }
    if (_roles.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.t('staffRolesEmptyHint'),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: s.t('staffManageRoles'),
            onPressed: _openManageRoles,
          ),
        ],
      );
    }
    return Column(
      children: [
        for (final role in _roles) ...[
          _StaffRoleCard(
            title: role.displayName(locale),
            description: s
                .t('staffRolePermissionsCount')
                .replaceAll('{count}', '${role.permissions.length}'),
            icon: Icons.badge_outlined,
            selected: _roleId == role.id,
            accent: AppColors.primary,
            onTap: () {
              setState(() => _roleId = role.id);
              _formKey.currentState?.validate();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _openManageRoles,
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: Text(s.t('staffManageRoles')),
          ),
        ),
      ],
    );
  }

  String _passwordHint(AppStrings s) {
    if (_isEdit) return s.t('staffPasswordHintEdit');
    return s.t('staffPasswordHintCreate');
  }

  String _strengthLabel(AppStrings s, _PasswordStrength strength) {
    return switch (strength) {
      _PasswordStrength.none => '',
      _PasswordStrength.weak => s.t('staffPasswordStrengthWeak'),
      _PasswordStrength.fair => s.t('staffPasswordStrengthFair'),
      _PasswordStrength.good => s.t('staffPasswordStrengthGood'),
      _PasswordStrength.strong => s.t('staffPasswordStrengthStrong'),
    };
  }

  Color _strengthColor(_PasswordStrength strength) {
    return switch (strength) {
      _PasswordStrength.none => AppColors.border,
      _PasswordStrength.weak => AppColors.error,
      _PasswordStrength.fair => Colors.orange.shade600,
      _PasswordStrength.good => AppColors.primary,
      _PasswordStrength.strong => AppColors.success,
    };
  }

  int _strengthBars(_PasswordStrength strength) {
    return switch (strength) {
      _PasswordStrength.none => 0,
      _PasswordStrength.weak => 1,
      _PasswordStrength.fair => 2,
      _PasswordStrength.good => 3,
      _PasswordStrength.strong => 4,
    };
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final messages = _messages(s);
    final canSubmit = _canSubmit(s);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final strength = _evaluatePasswordStrength(_password.text);
    final confirm = _confirmPassword.text.trim();
    final password = _password.text.trim();
    final showMatchHint = password.isNotEmpty || confirm.isNotEmpty;
    final passwordsMatch = password.isNotEmpty && password == confirm;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.softPurple,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _isEdit
                            ? Icons.badge_outlined
                            : Icons.person_add_alt_1_rounded,
                        color: AppColors.accentPurple.withValues(alpha: 0.9),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit ? s.t('editStaffTitle') : s.t('addStaff'),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  height: 1.2,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.t('staffFormSubtitle'),
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _saving || _saveSuccess
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: s.t('cancel'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      formScrollBottomPadding(context) + keyboardInset,
                    ),
                    children: [
                      FormSectionCard(
                        title: s.t('staffFormSectionRole'),
                        subtitle: s.t('staffRoleJobLabel'),
                        leadingIcon: Icons.work_outline_rounded,
                        child: _buildRolePicker(context, s, locale),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FormSectionCard(
                        title: s.t('staffMenusSectionTitle'),
                        subtitle: s.t('staffMenusSectionSubtitle'),
                        leadingIcon: Icons.restaurant_menu_rounded,
                        child: _buildMenuPicker(context, s, locale),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FormSectionCard(
                        title: s.t('staffFormSectionProfile'),
                        leadingIcon: Icons.person_outline_rounded,
                        child: Column(
                          children: [
                            AppTextFormField(
                              fieldKey: _nameFieldKey,
                              focusNode: _nameFocus,
                              label: s.t('staffNameLabel'),
                              controller: _name,
                              required: true,
                              hint: s.t('staffNamePlaceholder'),
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              onFieldSubmitted: (_) =>
                                  _emailFocus.requestFocus(),
                              validator: (v) => validateStaffName(v, messages),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextFormField(
                              fieldKey: _emailFieldKey,
                              focusNode: _emailFocus,
                              label: s.t('email'),
                              controller: _email,
                              required: true,
                              hint: s.t('staffEmailPlaceholder'),
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              textDirection: TextDirection.ltr,
                              textAlign: isRtl
                                  ? TextAlign.right
                                  : TextAlign.left,
                              onFieldSubmitted: (_) =>
                                  _passwordFocus.requestFocus(),
                              validator: (v) => validateStaffEmail(
                                v,
                                messages,
                                required: _emailRequired,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FormSectionCard(
                        title: s.t('staffFormSectionAccess'),
                        subtitle: _passwordHint(s),
                        leadingIcon: Icons.lock_outline_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextFormField(
                              fieldKey: _passwordFieldKey,
                              focusNode: _passwordFocus,
                              label: _isEdit
                                  ? s.t('staffPasswordOptional')
                                  : s.t('password'),
                              controller: _password,
                              required: _passwordRequired,
                              hint: s.t('staffPasswordPlaceholder'),
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              enableSuggestions: false,
                              autocorrect: false,
                              textDirection: TextDirection.ltr,
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: AppColors.textSubtle,
                                ),
                                tooltip: _obscurePassword
                                    ? s.t('showPassword')
                                    : s.t('hidePassword'),
                              ),
                              onFieldSubmitted: (_) =>
                                  _confirmFocus.requestFocus(),
                              validator: (v) => validateStaffPassword(
                                v,
                                messages,
                                required: _passwordRequired,
                              ),
                            ),
                            if (password.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              _PasswordStrengthMeter(
                                activeBars: _strengthBars(strength),
                                color: _strengthColor(strength),
                                label: _strengthLabel(s, strength),
                                strengthLabel: s.t(
                                  'staffPasswordStrengthLabel',
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            AppTextFormField(
                              fieldKey: _confirmPasswordFieldKey,
                              focusNode: _confirmFocus,
                              label: s.t('confirmPassword'),
                              controller: _confirmPassword,
                              required: _passwordRequired,
                              hint: s.t('staffConfirmPasswordPlaceholder'),
                              obscureText: _obscureConfirm,
                              textInputAction: TextInputAction.done,
                              enableSuggestions: false,
                              autocorrect: false,
                              textDirection: TextDirection.ltr,
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: AppColors.textSubtle,
                                ),
                                tooltip: _obscureConfirm
                                    ? s.t('showPassword')
                                    : s.t('hidePassword'),
                              ),
                              onFieldSubmitted: (_) {
                                if (canSubmit) _save();
                              },
                              validator: (v) => validateStaffConfirmPassword(
                                _password.text,
                                v,
                                messages,
                                passwordRequired: _passwordRequired,
                              ),
                            ),
                            if (showMatchHint && confirm.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              _PasswordMatchHint(
                                matches: passwordsMatch,
                                matchText: s.t('staffPasswordsMatch'),
                                noMatchText: s.t('staffPasswordsNoMatch'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FormSectionCard(
                        title: s.t('staffFormSectionStatus'),
                        leadingIcon: Icons.toggle_on_outlined,
                        child: FormStatusSegment(
                          value: _isActive,
                          onChanged: (v) => setState(() => _isActive = v),
                          activeLabel: s.t('staffActive'),
                          inactiveLabel: s.t('staffInactive'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.98),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.8),
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppSecondaryButton(
                          label: s.t('cancel'),
                          onPressed: _saving || _saveSuccess
                              ? null
                              : () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: AppPrimaryButton(
                          label: _isEdit ? s.t('save') : s.t('create'),
                          loading: _saving,
                          success: _saveSuccess,
                          onPressed: canSubmit ? _save : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StaffRoleCard extends StatelessWidget {
  const _StaffRoleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.06)
          : AppColors.pageBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.45)
                  : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.12)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? accent : AppColors.textSubtle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? accent : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? accent : Colors.transparent,
                  border: Border.all(
                    color: selected ? accent : AppColors.borderStrong,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordStrengthMeter extends StatelessWidget {
  const _PasswordStrengthMeter({
    required this.activeBars,
    required this.color,
    required this.label,
    required this.strengthLabel,
  });

  final int activeBars;
  final Color color;
  final String label;
  final String strengthLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: List.generate(4, (index) {
            final active = index < activeBars;
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(end: index < 3 ? 6 : 0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 4,
                  decoration: BoxDecoration(
                    color: active ? color : AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            );
          }),
        ),
        if (label.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '$strengthLabel: $label',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ],
    );
  }
}

class _PasswordMatchHint extends StatelessWidget {
  const _PasswordMatchHint({
    required this.matches,
    required this.matchText,
    required this.noMatchText,
  });

  final bool matches;
  final String matchText;
  final String noMatchText;

  @override
  Widget build(BuildContext context) {
    final color = matches ? AppColors.success : AppColors.error;
    return Row(
      children: [
        Icon(
          matches
              ? Icons.check_circle_outline_rounded
              : Icons.error_outline_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            matches ? matchText : noMatchText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
