import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../shared/widgets/photo_picker_tile.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';

class CreateMenuScreen extends ConsumerStatefulWidget {
  const CreateMenuScreen({super.key});

  @override
  ConsumerState<CreateMenuScreen> createState() => _CreateMenuScreenState();
}

class _CreateMenuScreenState extends ConsumerState<CreateMenuScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameEn = TextEditingController();
  final _nameAr = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _descriptionAr = TextEditingController();
  final _slug = TextEditingController();
  String _currency = 'EGP';
  String? _logoPath;
  bool _slugChecking = false;
  bool? _slugAvailable;
  Timer? _slugDebounce;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    attachLiveFormListeners(
      [_nameEn, _nameAr, _descriptionEn, _descriptionAr, _slug],
      _onFormChanged,
    );
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    detachLiveFormListeners(
      [_nameEn, _nameAr, _descriptionEn, _descriptionAr, _slug],
      _onFormChanged,
    );
    _nameEn.dispose();
    _nameAr.dispose();
    _descriptionEn.dispose();
    _descriptionAr.dispose();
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
    if (_logoPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('logoRequired'))),
      );
      return;
    }
    if (_slugAvailable == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('slugTaken'))),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final upload = await ref.read(uploadRepositoryProvider).uploadFile(
            filePath: _logoPath!,
            type: 'logos',
          );
      if (upload.url == null) throw Exception(s.t('logoUploadFailed'));

      await ref.read(menusRepositoryProvider).createMenu({
        'nameEn': _nameEn.text.trim(),
        'nameAr': _nameAr.text.trim(),
        'descriptionEn': _descriptionEn.text.trim(),
        'descriptionAr': _descriptionAr.text.trim(),
        'slug': _slug.text.trim(),
        'currency': _currency,
        'logo': upload.url,
      });
      await ref.read(firebaseAnalyticsServiceProvider).logMenuCreated();

      if (mounted) context.pop();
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

  bool get _hasInvalidEnglish => hasInvalidEnglishFieldValues([
        _nameEn.text,
        _descriptionEn.text,
      ]);

  bool _canSubmit(AppStrings s) {
    if (_submitting || _hasInvalidEnglish) return false;
    if (_logoPath == null) return false;
    if (_slugChecking || _slugAvailable == false) return false;
    return isFormFieldsValid([
      () => validateRequired(_nameEn.text, s.t('nameEn')),
      () => validateRequired(_nameAr.text, s.t('nameAr')),
      () => validateSlug(
            _slug.text,
            requiredMsg: s.t('slugRequired'),
            minMsg: s.t('slugMin'),
            invalidMsg: s.t('slugInvalid'),
          ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return FormScreenScaffold(
      title: s.t('createMenu'),
      fallbackRoute: '/menus',
      saveLabel: s.t('create'),
      onSave: _canSubmit(s) ? _submit : null,
      saveLoading: _submitting,
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormSectionCard(
              title: s.t('logo'),
              subtitle: s.t('logoRequired'),
              child: PhotoPickerTile(
                locale: locale,
                imagePath: _logoPath,
                onImagePicked: (path) => setState(() => _logoPath = path),
                onRemove: () => setState(() => _logoPath = null),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('createMenu'),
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
                    maxLines: 2,
                    englishOnly: true,
                    englishHelperText: s.t('englishFieldHelper'),
                    englishInvalidMessage: s.t('englishFieldInvalid'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFormField(
                    label: s.t('descriptionAr'),
                    controller: _descriptionAr,
                    maxLines: 2,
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
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: InputDecoration(labelText: s.t('currency')),
                    items: const [
                      DropdownMenuItem(value: 'EGP', child: Text('EGP')),
                      DropdownMenuItem(value: 'SAR', child: Text('SAR')),
                      DropdownMenuItem(value: 'AED', child: Text('AED')),
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                    ],
                    onChanged: (v) => setState(() => _currency = v ?? 'EGP'),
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
