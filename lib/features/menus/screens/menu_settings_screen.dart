import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/mutation_payload.dart';
import '../../../core/utils/validators.dart';
import '../menu_health/menu_owner_refresh.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../data/import_currency_utils.dart';
import '../widgets/menu_currency_dropdown.dart';
import '../utils/menu_delete_flow.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../shared/widgets/photo_picker_tile.dart';
import '../../../theme/app_theme.dart';

String formatSettingsPercent(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(2);
}

class MenuSettingsScreen extends ConsumerStatefulWidget {
  const MenuSettingsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuSettingsScreen> createState() => _MenuSettingsScreenState();
}

class _MenuSettingsScreenState extends ConsumerState<MenuSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameEn = TextEditingController();
  final _nameAr = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _descriptionAr = TextEditingController();
  final _taxPercent = TextEditingController();
  final _servicePercent = TextEditingController();
  MenuModel? _menu;
  String? _logoPath;
  String _currency = kDefaultMenuCurrency;
  bool _isActive = false;
  bool _chatbotEnabled = true;
  bool _taxEnabled = false;
  bool _serviceEnabled = false;
  bool _loading = true;
  bool _saving = false;
  bool _togglingChatbot = false;
  Map<String, dynamic>? _originalPayload;

  @override
  void initState() {
    super.initState();
    attachLiveFormListeners([
      _nameEn,
      _nameAr,
      _descriptionEn,
      _descriptionAr,
    ], _onFormChanged);
    _load();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    detachLiveFormListeners([
      _nameEn,
      _nameAr,
      _descriptionEn,
      _descriptionAr,
    ], _onFormChanged);
    _nameEn.dispose();
    _nameAr.dispose();
    _descriptionEn.dispose();
    _descriptionAr.dispose();
    _taxPercent.dispose();
    _servicePercent.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      if (!mounted) return;
      final menu = detail.menu;
      _nameEn.text = menu.nameEn;
      _nameAr.text = menu.nameAr;
      _descriptionEn.text = menu.descriptionEn ?? '';
      _descriptionAr.text = menu.descriptionAr ?? '';
      _isActive = menu.isActive;
      _chatbotEnabled = menu.chatbotEnabled;
      _taxEnabled = menu.taxEnabled;
      _taxPercent.text = menu.taxPercent != null
          ? formatSettingsPercent(menu.taxPercent!)
          : '';
      _serviceEnabled = menu.serviceEnabled;
      _servicePercent.text = menu.servicePercent != null
          ? formatSettingsPercent(menu.servicePercent!)
          : '';
      _currency = menuCurrencyDropdownValue(menu.currency);
      setState(() {
        _menu = menu;
        _loading = false;
        _originalPayload = _buildSettingsPayload(logoUrl: menu.logo);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, dynamic> _buildSettingsPayload({String? logoUrl}) {
    return {
      'nameEn': _nameEn.text.trim(),
      'nameAr': _nameAr.text.trim(),
      'descriptionEn': _descriptionEn.text.trim(),
      'descriptionAr': _descriptionAr.text.trim(),
      'currency': _currency,
      'isActive': _isActive,
      'chatbotEnabled': _chatbotEnabled,
      'logo': logoUrl,
      'taxEnabled': _taxEnabled,
      'taxPercent': _taxEnabled && _taxPercent.text.trim().isNotEmpty
          ? double.tryParse(_taxPercent.text.trim())
          : null,
      'serviceEnabled': _serviceEnabled,
      'servicePercent':
          _serviceEnabled && _servicePercent.text.trim().isNotEmpty
          ? double.tryParse(_servicePercent.text.trim())
          : null,
    };
  }

  bool get _hasInvalidEnglish =>
      hasInvalidEnglishFieldValues([_nameEn.text, _descriptionEn.text]);

  String? _validatePercent(String invalidMessage, String value, bool enabled) {
    if (!enabled) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0 || parsed > 100) {
      return invalidMessage;
    }
    return null;
  }

  bool get _isTaxServiceValid =>
      _validatePercent('invalid', _taxPercent.text, _taxEnabled) == null &&
      _validatePercent('invalid', _servicePercent.text, _serviceEnabled) ==
          null;

  bool _canSave(AppStrings s) {
    if (_saving || _loading || _menu == null || _hasInvalidEnglish) {
      return false;
    }
    if (!_isTaxServiceValid) return false;
    return isFormFieldsValid([
      () => validateRequired(_nameEn.text, s.t('nameEn')),
      () => validateRequired(_nameAr.text, s.t('nameAr')),
    ]);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate() || _menu == null) return;
    final s = AppStrings(ref.read(localeProvider));
    setState(() => _saving = true);
    try {
      String? logoUrl = _menu!.logo;
      if (_logoPath != null) {
        final upload = await ref
            .read(uploadRepositoryProvider)
            .uploadFile(filePath: _logoPath!, type: 'logos');
        logoUrl = upload.url;
        if (logoUrl == null) throw Exception(s.t('logoUploadFailed'));
      }

      final payload = _buildSettingsPayload(logoUrl: logoUrl);
      if (mutationPayloadEquals(payload, _originalPayload)) {
        // No-op save: keep dirty-check (skip API) but give the same UX as a
        // successful save so the sticky Save action never feels broken.
        if (mounted) {
          EnsmenuNotification.success(context, s.t('settingsSaved'));
        }
        return;
      }

      await ref.read(menusRepositoryProvider).updateMenu(widget.menuId, payload);

      refreshMenuOwnerData(ref, widget.menuId);

      if (mounted) {
        EnsmenuNotification.success(context, s.t('settingsSaved'));
      }
      await _load();
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleChatbot(bool enabled) async {
    if (_menu == null || _togglingChatbot || _chatbotEnabled == enabled) return;

    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final previous = _chatbotEnabled;

    setState(() {
      _chatbotEnabled = enabled;
      _togglingChatbot = true;
    });

    try {
      await ref.read(menusRepositoryProvider).updateMenu(widget.menuId, {
        'chatbotEnabled': enabled,
      });
      refreshMenuOwnerData(ref, widget.menuId);
      if (mounted) {
        EnsmenuNotification.success(context, s.t('settingsSaved'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _chatbotEnabled = previous);
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _togglingChatbot = false);
    }
  }

  Future<void> _deleteMenu() async {
    final locale = ref.read(localeProvider);
    if (_menu == null) return;
    await deleteMenuAndReturnToList(
      context: context,
      ref: ref,
      menuId: widget.menuId,
      menuName: _menu!.localizedName(locale),
      locale: locale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    if (_loading) {
      return OwnerScaffold(
        showBack: true,
        onBack: () => context.go('/menus/${widget.menuId}'),
        title: s.t('settingsTitle'),
        body: EnsmenuLoadingScreen(
          message: s.t('loadingSettings'),
          compact: true,
        ),
      );
    }

    if (_menu == null) {
      return OwnerScaffold(
        showBack: true,
        onBack: () => context.go('/menus'),
        title: s.t('settingsTitle'),
        body: Center(child: Text(s.t('loading'))),
      );
    }

    final logoPreview = _logoPath ?? _menu?.logo;

    return FormScreenScaffold(
      title: s.t('settingsTitle'),
      fallbackRoute: '/menus/${widget.menuId}',
      saveLabel: s.t('saveChanges'),
      onSave: _canSave(s) ? _save : null,
      saveLoading: _saving,
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.t('settingsSubtitle'),
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.lg),
            FormSectionCard(
              title: s.t('generalInformation'),
              child: Column(
                children: [
                  AppTextFormField(
                    label: s.t('nameEn'),
                    controller: _nameEn,
                    required: true,
                    englishOnly: true,
                    englishHelperText: s.t('englishFieldHelper'),
                    englishInvalidMessage: s.t('englishFieldInvalid'),
                    onChanged: (_) => setState(() {}),
                    validator: (v) => validateRequired(v, s.t('nameEn')),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFormField(
                    label: s.t('nameAr'),
                    controller: _nameAr,
                    required: true,
                    validator: (v) => validateRequired(v, s.t('nameAr')),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFormField(
                    label: s.t('descriptionEn'),
                    controller: _descriptionEn,
                    maxLines: 3,
                    englishOnly: true,
                    englishHelperText: s.t('englishFieldHelper'),
                    englishInvalidMessage: s.t('englishFieldInvalid'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFormField(
                    label: s.t('descriptionAr'),
                    controller: _descriptionAr,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('logoSection'),
              child: PhotoPickerTile(
                locale: locale,
                imagePath: logoPreview,
                onImagePicked: (path) => setState(() => _logoPath = path),
                onRemove: () => setState(() => _logoPath = null),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('currencySection'),
              child: MenuCurrencyDropdown(
                value: _currency,
                locale: locale,
                labelText: s.t('currency'),
                enabled: !_saving,
                onChanged: (v) => setState(() => _currency = v),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('statusSection'),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                title: Text(
                  _isActive ? s.t('active') : s.t('paused'),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  s.t('menuStatus'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('chatbotEnabled'),
              subtitle: s.t('chatbotEnabledDescription'),
              leadingIcon: Icons.chat_bubble_outline,
              child: Row(
                children: [
                  Text(
                    _chatbotEnabled
                        ? s.t('chatbotEnabledOn')
                        : s.t('chatbotEnabledOff'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  if (_togglingChatbot)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Switch(
                      value: _chatbotEnabled,
                      activeThumbColor: AppColors.accentPurple,
                      onChanged: _saving ? null : _toggleChatbot,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('taxServiceTitle'),
              subtitle: s.t('taxServiceDescription'),
              leadingIcon: Icons.receipt_long_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.t('taxEnabled'),
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      Switch(
                        value: _taxEnabled,
                        activeThumbColor: AppColors.accentPurple,
                        onChanged: (v) => setState(() => _taxEnabled = v),
                      ),
                    ],
                  ),
                  if (_taxEnabled) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppTextFormField(
                      label: s.t('taxPercent'),
                      controller: _taxPercent,
                      hint: s.t('taxPercentPlaceholder'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) => _validatePercent(
                        s.t('taxPercentInvalid'),
                        v ?? '',
                        _taxEnabled,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.t('serviceEnabled'),
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      Switch(
                        value: _serviceEnabled,
                        activeThumbColor: AppColors.accentPurple,
                        onChanged: (v) => setState(() => _serviceEnabled = v),
                      ),
                    ],
                  ),
                  if (_serviceEnabled) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppTextFormField(
                      label: s.t('servicePercent'),
                      controller: _servicePercent,
                      hint: s.t('servicePercentPlaceholder'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) => _validatePercent(
                        s.t('servicePercentInvalid'),
                        v ?? '',
                        _serviceEnabled,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('dangerZone'),
              child: AppSecondaryButton(
                label: s.t('deleteMenu'),
                onPressed: _deleteMenu,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
