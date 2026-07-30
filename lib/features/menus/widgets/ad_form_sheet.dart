import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/mutation_payload.dart';
import '../../../core/utils/validators.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../shared/widgets/photo_picker_tile.dart';
import '../../../theme/app_theme.dart';
import '../data/ads_repository.dart';
import '../utils/ad_validators.dart';

Future<bool?> showAdFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required int menuId,
  MenuAd? ad,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pageBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _AdFormSheet(menuId: menuId, ad: ad),
  );
}

class _AdFormSheet extends ConsumerStatefulWidget {
  const _AdFormSheet({required this.menuId, this.ad});

  final int menuId;
  final MenuAd? ad;

  @override
  ConsumerState<_AdFormSheet> createState() => _AdFormSheetState();
}

class _AdFormSheetState extends ConsumerState<_AdFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _linkFocus = FocusNode();
  late final TextEditingController _title;
  late final TextEditingController _titleAr;
  late final TextEditingController _content;
  late final TextEditingController _contentAr;
  late final TextEditingController _linkUrl;
  String? _imageUrl;
  String? _localPreviewPath;
  String? _uploadError;
  bool _saving = false;
  Map<String, dynamic>? _originalPayload;

  bool get _isEdit => widget.ad != null;

  bool get _hasImage =>
      (_localPreviewPath != null && _localPreviewPath!.isNotEmpty) ||
      (_imageUrl?.isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    final ad = widget.ad;
    _title = TextEditingController(text: ad?.title ?? '');
    _titleAr = TextEditingController(text: ad?.titleAr ?? '');
    _content = TextEditingController(text: ad?.content ?? '');
    _contentAr = TextEditingController(text: ad?.contentAr ?? '');
    _linkUrl = TextEditingController(text: ad?.linkUrl ?? '');
    _imageUrl = ad?.imageUrl;
    if (_isEdit) {
      _originalPayload = _buildAdPayload(imageUrl: ad?.imageUrl);
    }
    attachLiveFormListeners([
      _title,
      _titleAr,
      _content,
      _contentAr,
      _linkUrl,
    ], _onFormChanged);
  }

  Map<String, dynamic> _buildAdPayload({required String? imageUrl}) {
    final link = _linkUrl.text.trim();
    final url = imageUrl?.trim();
    return {
      'title': _title.text.trim(),
      'titleAr': _titleAr.text.trim(),
      'content': _content.text.trim(),
      'contentAr': _contentAr.text.trim(),
      'linkUrl': link.isEmpty ? null : link,
      'imageUrl': url,
      'image': url,
      'position': widget.ad?.position ?? 'banner',
    };
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    detachLiveFormListeners([
      _title,
      _titleAr,
      _content,
      _contentAr,
      _linkUrl,
    ], _onFormChanged);
    _title.dispose();
    _titleAr.dispose();
    _content.dispose();
    _contentAr.dispose();
    _linkUrl.dispose();
    _linkFocus.dispose();
    super.dispose();
  }

  String? _linkErrorText(AppStrings s) {
    if (_linkUrl.text.trim().isEmpty) return null;
    return validateAdLinkUrl(_linkUrl.text, s.t('adLinkUrlInvalid'));
  }

  bool get _hasInvalidEnglish =>
      hasInvalidEnglishFieldValues([_title.text, _content.text]);

  bool _canSubmit(AppStrings s) {
    if (_saving || _hasInvalidEnglish) return false;
    return isAdFormValid(
      titleAr: _titleAr.text,
      titleEn: _title.text,
      contentAr: _contentAr.text,
      contentEn: _content.text,
      linkUrl: _linkUrl.text,
      linkInvalidMsg: s.t('adLinkUrlInvalid'),
      hasImage: _hasImage,
    );
  }

  Future<String?> _resolveImageUrl() async {
    if (_localPreviewPath == null) return _imageUrl;

    final upload = await ref
        .read(uploadRepositoryProvider)
        .uploadFile(filePath: _localPreviewPath!, type: 'ads');
    return upload.url;
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    EnsmenuNotification.error(context, message);
  }

  Future<void> _submit() async {
    if (_saving) return;
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);

    final linkError = _linkErrorText(s);
    if (!_canSubmit(s) ||
        !_formKey.currentState!.validate() ||
        linkError != null) {
      if (linkError != null) setState(() {});
      return;
    }

    setState(() {
      _saving = true;
      _uploadError = null;
    });

    try {
      final imageUrl = await _resolveImageUrl();
      if (!mounted) return;
      if (imageUrl == null || imageUrl.isEmpty) {
        _showErrorSnackBar(s.t('adImageRequired'));
        return;
      }

      final payload = _buildAdPayload(imageUrl: imageUrl);

      final repo = ref.read(adsRepositoryProvider);
      if (_isEdit) {
        if (mutationPayloadEquals(payload, _originalPayload)) {
          if (mounted) Navigator.of(context).pop(true);
          return;
        }
        await repo.updateAd(widget.menuId, widget.ad!.id, payload);
      } else {
        await repo.createAd(widget.menuId, payload);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      if (isSessionExpiredError(e)) {
        Navigator.of(context).pop();
        return;
      }

      final message = e is ApiException
          ? e.message
          : apiErrorMessage(e, locale);

      if (_localPreviewPath != null) {
        setState(() => _uploadError = message);
      }

      _showErrorSnackBar(
        _localPreviewPath != null ? s.t('adUploadFailed') : message,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final linkError = _linkErrorText(s);
    final canSubmit = _canSubmit(s);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.55,
        maxChildSize: 0.95,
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
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEdit ? s.t('editAdTitle') : s.t('addAd'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _saving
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
                        title: s.t('adImageSection'),
                        subtitle: s.t('adImageHint'),
                        leadingIcon: Icons.image_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PhotoPickerTile(
                              locale: locale,
                              localFilePath: _localPreviewPath,
                              remoteImageUrl: _imageUrl,
                              isUploading: _saving,
                              onImagePicked: (path) {
                                setState(() {
                                  _localPreviewPath = path;
                                  _imageUrl = null;
                                  _uploadError = null;
                                });
                              },
                              onRemove: () {
                                setState(() {
                                  _localPreviewPath = null;
                                  _imageUrl = null;
                                  _uploadError = null;
                                });
                              },
                            ),
                            if (_uploadError != null &&
                                _localPreviewPath != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _uploadError!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              OutlinedButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () {
                                        setState(() => _uploadError = null);
                                        _submit();
                                      },
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: Text(s.t('retry')),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Theme.of(
                                    context,
                                  ).colorScheme.error,
                                  side: BorderSide(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.error.withValues(alpha: 0.35),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.input,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (_hasImage) ...[
                              const SizedBox(height: AppSpacing.sm),
                              OutlinedButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () async {
                                        final picked = await ImagePicker()
                                            .pickImage(
                                              source: ImageSource.gallery,
                                            );
                                        if (picked == null || !mounted) return;
                                        setState(() {
                                          _localPreviewPath = picked.path;
                                          _imageUrl = null;
                                          _uploadError = null;
                                        });
                                      },
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 18,
                                ),
                                label: Text(s.t('adChangeImage')),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.accentPurple,
                                  side: BorderSide(
                                    color: AppColors.accentPurple.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.input,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FormSectionCard(
                        title: s.t('adContentSection'),
                        leadingIcon: Icons.article_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextFormField(
                              label: s.t('adTitleAr'),
                              controller: _titleAr,
                              required: true,
                              textInputAction: TextInputAction.next,
                              validator: (v) => validateAdRequired(
                                v,
                                s.t('adTitleArRequired'),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextFormField(
                              label: s.t('adTitleEn'),
                              controller: _title,
                              required: true,
                              englishOnly: true,
                              englishInvalidMessage: s.t('adTitleEnRequired'),
                              textInputAction: TextInputAction.next,
                              validator: (v) => validateAdRequired(
                                v,
                                s.t('adTitleEnRequired'),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextFormField(
                              label: s.t('adContentAr'),
                              controller: _contentAr,
                              required: true,
                              maxLines: 3,
                              minLines: 2,
                              textInputAction: TextInputAction.newline,
                              validator: (v) => validateAdRequired(
                                v,
                                s.t('adContentArRequired'),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextFormField(
                              label: s.t('adContentEn'),
                              controller: _content,
                              required: true,
                              englishOnly: true,
                              englishInvalidMessage: s.t('adContentEnRequired'),
                              maxLines: 3,
                              minLines: 2,
                              textInputAction: TextInputAction.newline,
                              validator: (v) => validateAdRequired(
                                v,
                                s.t('adContentEnRequired'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextFormField(
                        label: s.t('adLinkUrl'),
                        controller: _linkUrl,
                        focusNode: _linkFocus,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        prefixIcon: const Icon(
                          Icons.link_rounded,
                          size: 20,
                          color: AppColors.textSubtle,
                        ),
                        errorText: linkError,
                        hint: 'https://example.com',
                        textDirection: TextDirection.ltr,
                        onFieldSubmitted: (_) => _linkFocus.unfocus(),
                      ),
                    ],
                  ),
                ),
              ),
              FormStickySaveBar(
                label: s.t('saveChanges'),
                onPressed: canSubmit ? _submit : null,
                loading: _saving,
              ),
            ],
          );
        },
      ),
    );
  }
}
