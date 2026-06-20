import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/validators.dart';
import '../menu_health/menu_owner_refresh.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../data/import_currency_utils.dart';
import '../utils/menu_delete_flow.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../shared/widgets/photo_picker_tile.dart';
import '../../../theme/app_theme.dart';

class MenuSettingsScreen extends ConsumerStatefulWidget {
  const MenuSettingsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuSettingsScreen> createState() =>
      _MenuSettingsScreenState();
}

class _MenuSettingsScreenState extends ConsumerState<MenuSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameEn = TextEditingController();
  final _nameAr = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _descriptionAr = TextEditingController();
  MenuModel? _menu;
  String? _logoPath;
  String _currency = kDefaultMenuCurrency;
  bool _isActive = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    attachLiveFormListeners(
      [_nameEn, _nameAr, _descriptionEn, _descriptionAr],
      _onFormChanged,
    );
    _load();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    detachLiveFormListeners(
      [_nameEn, _nameAr, _descriptionEn, _descriptionAr],
      _onFormChanged,
    );
    _nameEn.dispose();
    _nameAr.dispose();
    _descriptionEn.dispose();
    _descriptionAr.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final detail =
          await ref.read(menusRepositoryProvider).fetchMenuDetail(widget.menuId);
      final menu = detail.menu;
      _nameEn.text = menu.nameEn;
      _nameAr.text = menu.nameAr;
      _descriptionEn.text = menu.descriptionEn ?? '';
      _descriptionAr.text = menu.descriptionAr ?? '';
      _isActive = menu.isActive;
      _currency = (menu.currency.trim().isNotEmpty ? menu.currency.trim() : kDefaultMenuCurrency)
          .toUpperCase();
      setState(() {
        _menu = menu;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  bool get _hasInvalidEnglish => hasInvalidEnglishFieldValues([
        _nameEn.text,
        _descriptionEn.text,
      ]);

  bool _canSave(AppStrings s) {
    if (_saving || _loading || _menu == null || _hasInvalidEnglish) return false;
    return isFormFieldsValid([
      () => validateRequired(_nameEn.text, s.t('nameEn')),
      () => validateRequired(_nameAr.text, s.t('nameAr')),
    ]);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _menu == null) return;
    final s = AppStrings(ref.read(localeProvider));
    setState(() => _saving = true);
    try {
      String? logoUrl = _menu!.logo;
      if (_logoPath != null) {
        final upload = await ref.read(uploadRepositoryProvider).uploadFile(
              filePath: _logoPath!,
              type: 'logos',
            );
        logoUrl = upload.url;
        if (logoUrl == null) throw Exception(s.t('logoUploadFailed'));
      }

      await ref.read(menusRepositoryProvider).updateMenu(widget.menuId, {
        'nameEn': _nameEn.text.trim(),
        'nameAr': _nameAr.text.trim(),
        'descriptionEn': _descriptionEn.text.trim(),
        'descriptionAr': _descriptionAr.text.trim(),
        'currency': _currency,
        'isActive': _isActive,
        'logo': logoUrl,
      });

      refreshMenuOwnerData(ref, widget.menuId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('settingsSaved'))),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
        body: EnsmenuLoadingScreen(message: s.t('loadingSettings'), compact: true),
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
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 13),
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
              child: DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: InputDecoration(labelText: s.t('currency')),
                items: [
                  for (final code in kMenuCurrencies)
                    DropdownMenuItem(value: code, child: Text(code)),
                ],
                onChanged: _saving
                    ? null
                    : (v) => setState(
                          () => _currency =
                              (v ?? kDefaultMenuCurrency).toUpperCase(),
                        ),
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
