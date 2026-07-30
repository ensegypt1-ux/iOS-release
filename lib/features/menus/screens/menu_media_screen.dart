import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/menu/work_hours.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../menu_health/menu_owner_refresh.dart';
import '../../../features/menus/widgets/working_hours_editor.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';

class MenuMediaScreen extends ConsumerStatefulWidget {
  const MenuMediaScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuMediaScreen> createState() => _MenuMediaScreenState();
}

class _HoursScrollMarker extends StatefulWidget {
  const _HoursScrollMarker({required this.onScrolled});

  final VoidCallback onScrolled;

  @override
  State<_HoursScrollMarker> createState() => _HoursScrollMarkerState();
}

class _HoursScrollMarkerState extends State<_HoursScrollMarker> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
      widget.onScrolled();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _MenuMediaScreenState extends ConsumerState<MenuMediaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _facebook = TextEditingController();
  final _instagram = TextEditingController();
  final _twitter = TextEditingController();
  final _whatsapp = TextEditingController();
  final _addressAr = TextEditingController();
  final _addressEn = TextEditingController();
  final _phone = TextEditingController();
  final _wifiName = TextEditingController();
  final _wifiPassword = TextEditingController();
  WorkHours _workHours = initialWorkHours();
  bool _wifiEnabled = false;
  bool _loading = true;
  bool _saving = false;
  bool _pendingHoursScroll = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _facebook.dispose();
    _instagram.dispose();
    _twitter.dispose();
    _whatsapp.dispose();
    _addressAr.dispose();
    _addressEn.dispose();
    _phone.dispose();
    _wifiName.dispose();
    _wifiPassword.dispose();
    super.dispose();
  }

  bool get _shouldScrollToHours =>
      GoRouterState.of(context).uri.queryParameters['focus'] == 'hours';

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      if (!mounted) return;
      final menu = detail.menu;
      _facebook.text = menu.socialFacebook ?? '';
      _instagram.text = menu.socialInstagram ?? '';
      _twitter.text = menu.socialTwitter ?? '';
      _whatsapp.text = menu.socialWhatsapp ?? '';
      _addressAr.text = menu.addressAr ?? '';
      _addressEn.text = menu.addressEn ?? '';
      _phone.text = menu.phone ?? '';
      _wifiEnabled = menu.wifiEnabled;
      _wifiName.text = menu.wifiName ?? '';
      _wifiPassword.text = menu.wifiPassword ?? '';
      _workHours = normalizeWorkHours(menu.workingHours);
    } catch (_) {
      if (!mounted) return;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _pendingHoursScroll = _shouldScrollToHours;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      await ref.read(menusRepositoryProvider).updateMenu(widget.menuId, {
        'socialFacebook': _facebook.text.trim(),
        'socialInstagram': _instagram.text.trim(),
        'socialTwitter': _twitter.text.trim(),
        'socialWhatsapp': _whatsapp.text.trim(),
        'addressAr': _addressAr.text.trim(),
        'addressEn': _addressEn.text.trim(),
        'phone': _phone.text.trim(),
        'wifiEnabled': _wifiEnabled,
        'wifiName': _wifiName.text.trim(),
        'wifiPassword': _wifiPassword.text.trim(),
        'workingHours': workHoursToJson(_workHours),
      });
      refreshMenuOwnerData(ref, widget.menuId);
      await _load();
      if (mounted) {
        EnsmenuNotification.success(context, s.t('mediaSaved'));
      }
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool get _hasInvalidEnglish =>
      hasInvalidEnglishFieldValues([_addressEn.text]);

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return FormScreenScaffold(
      title: s.t('mediaTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      saveLabel: s.t('save'),
      onSave: _saving || _hasInvalidEnglish ? null : _save,
      saveLoading: _saving,
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.t('mediaSubtitle'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FormSectionCard(
                    title: s.t('socialLinks'),
                    leadingIcon: Icons.share_outlined,
                    child: Column(
                      children: [
                        AppTextFormField(
                          label: s.t('mediaLabelFacebook'),
                          controller: _facebook,
                          hint: s.t('mediaPlaceholderFacebook'),
                          keyboardType: TextInputType.url,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFormField(
                          label: s.t('mediaLabelInstagram'),
                          controller: _instagram,
                          hint: s.t('mediaPlaceholderInstagram'),
                          keyboardType: TextInputType.url,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFormField(
                          label: s.t('mediaLabelTwitter'),
                          controller: _twitter,
                          hint: s.t('mediaPlaceholderTwitter'),
                          keyboardType: TextInputType.url,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFormField(
                          label: s.t('mediaLabelWhatsApp'),
                          controller: _whatsapp,
                          hint: s.t('mediaPlaceholderWhatsApp'),
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FormSectionCard(
                    title: s.t('contactInfo'),
                    leadingIcon: Icons.mail_outline_rounded,
                    child: Column(
                      children: [
                        AppTextFormField(
                          label: s.t('addressAr'),
                          controller: _addressAr,
                          hint: s.t('mediaPlaceholderAddressAr'),
                          maxLines: 2,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFormField(
                          label: s.t('addressEn'),
                          controller: _addressEn,
                          hint: s.t('mediaPlaceholderAddressEn'),
                          maxLines: 2,
                          englishOnly: true,
                          englishInvalidMessage: s.t('englishFieldInvalid'),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextFormField(
                          label: s.t('phone'),
                          controller: _phone,
                          hint: s.t('mediaPlaceholderPhone'),
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FormSectionCard(
                    title: s.t('wifiSectionTitle'),
                    subtitle: s.t('wifiSectionSubtitle'),
                    leadingIcon: Icons.wifi_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _wifiEnabled
                                    ? s.t('wifiEnabledOn')
                                    : s.t('wifiEnabledOff'),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                            ),
                            Switch(
                              value: _wifiEnabled,
                              activeThumbColor: AppColors.accentPurple,
                              onChanged: (v) =>
                                  setState(() => _wifiEnabled = v),
                            ),
                          ],
                        ),
                        if (_wifiEnabled) ...[
                          const SizedBox(height: AppSpacing.sm),
                          AppTextFormField(
                            label: s.t('wifiNameLabel'),
                            controller: _wifiName,
                            hint: s.t('wifiNamePlaceholder'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppTextFormField(
                            label: s.t('wifiPasswordLabel'),
                            controller: _wifiPassword,
                            hint: s.t('wifiPasswordPlaceholder'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FormSectionCard(
                    title: s.t('businessHoursTitle'),
                    leadingIcon: Icons.schedule_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_pendingHoursScroll)
                          _HoursScrollMarker(
                            onScrolled: () =>
                                setState(() => _pendingHoursScroll = false),
                          ),
                        WorkingHoursEditor(
                          locale: locale,
                          hours: _workHours,
                          onChanged: (hours) =>
                              setState(() => _workHours = hours),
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
