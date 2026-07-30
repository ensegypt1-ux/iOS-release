import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';

/// Bottom sheet mirroring web "Copy menu" — creates a new menu from [source].
/// Returns `true` when a copy was created.
Future<bool?> showCopyMenuSheet(
  BuildContext context,
  WidgetRef ref, {
  required MenuModel source,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CopyMenuSheet(source: source),
  );
}

class _CopyMenuSheet extends ConsumerStatefulWidget {
  const _CopyMenuSheet({required this.source});

  final MenuModel source;

  @override
  ConsumerState<_CopyMenuSheet> createState() => _CopyMenuSheetState();
}

class _CopyMenuSheetState extends ConsumerState<_CopyMenuSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameEn = TextEditingController(text: widget.source.nameEn);
  late final _nameAr = TextEditingController(text: widget.source.nameAr);
  final _slug = TextEditingController();
  bool _copyProducts = false;
  bool _copySettings = true;
  bool _copyDesign = true;
  bool _copyMedia = true;
  bool _copyAddress = true;
  bool _submitting = false;
  bool _slugChecking = false;
  bool? _slugAvailable;
  Timer? _slugDebounce;

  @override
  void dispose() {
    _nameEn.dispose();
    _nameAr.dispose();
    _slug.dispose();
    _slugDebounce?.cancel();
    super.dispose();
  }

  void _onSlugChanged(String value) {
    final normalized = normalizeSlugInput(value);
    if (normalized != value) {
      _slug.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
    _slugDebounce?.cancel();
    if (normalized.length < 3) {
      setState(() {
        _slugAvailable = null;
        _slugChecking = false;
      });
      return;
    }
    setState(() => _slugChecking = true);
    _slugDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final result =
            await ref.read(menusRepositoryProvider).checkSlug(normalized);
        if (mounted) {
          setState(() {
            _slugAvailable = result.available;
            _slugChecking = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _slugChecking = false);
      }
    });
  }

  Future<void> _submit() async {
    final s = AppStrings(ref.read(localeProvider));
    if (widget.source.logo == null || widget.source.logo!.trim().isEmpty) {
      EnsmenuNotification.error(context, s.t('copyMenuLogoRequired'));
      return;
    }
    if (_slugAvailable == false) {
      EnsmenuNotification.warning(context, s.t('slugTaken'));
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final newMenuId = await ref.read(menusRepositoryProvider).copyMenu(
            widget.source.id,
            nameAr: _nameAr.text.trim(),
            nameEn: _nameEn.text.trim(),
            slug: _slug.text.trim(),
            copyProducts: _copyProducts,
            copySettings: _copySettings,
            copyDesign: _copyDesign,
            copyMedia: _copyMedia,
            copyAddress: _copyAddress,
          );
      if (!mounted) return;
      if (newMenuId != null) {
        EnsmenuNotification.success(context, s.t('menuCopiedSuccess'));
      }
      Navigator.of(context).pop(true);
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
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                s.t('copyMenuTitle'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                s.t('copyMenuSubtitle'),
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              AppTextFormField(
                label: s.t('nameEn'),
                controller: _nameEn,
                required: true,
                englishOnly: true,
                englishHelperText: s.t('englishFieldHelper'),
                englishInvalidMessage: s.t('englishFieldInvalid'),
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
                label: s.t('slug'),
                controller: _slug,
                required: true,
                helperText: s.t('slugInvalid'),
                textDirection: TextDirection.ltr,
                onChanged: (v) {
                  setState(() {});
                  _onSlugChanged(v);
                },
                suffixIcon: _slugChecking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : _slugAvailable == true
                        ? const Icon(Icons.check, color: AppColors.success)
                        : _slugAvailable == false
                            ? const Icon(Icons.close, color: AppColors.error)
                            : null,
                validator: (v) => validateSlug(
                  v,
                  requiredMsg: s.t('slugRequired'),
                  minMsg: s.t('slugMin'),
                  invalidMsg: s.t('slugInvalid'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                s.t('copyMenuSectionsTitle'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              CheckboxListTile(
                value: _copyProducts,
                onChanged: (v) => setState(() => _copyProducts = v ?? false),
                title: Text(s.t('copyMenuProducts')),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: _copySettings,
                onChanged: (v) => setState(() => _copySettings = v ?? false),
                title: Text(s.t('copyMenuSettings')),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: _copyDesign,
                onChanged: (v) => setState(() => _copyDesign = v ?? false),
                title: Text(s.t('copyMenuDesign')),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: _copyMedia,
                onChanged: (v) => setState(() => _copyMedia = v ?? false),
                title: Text(s.t('copyMenuMedia')),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: _copyAddress,
                onChanged: (v) => setState(() => _copyAddress = v ?? false),
                title: Text(s.t('copyMenuAddress')),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(s.t('copyMenuAction')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
