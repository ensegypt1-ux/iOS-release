import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/image_search_query.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/mutation_payload.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../shared/widgets/pexels_image_picker_sheet.dart';
import '../../../shared/widgets/photo_picker_tile.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';
import '../../menus/menu_health/menu_owner_refresh.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({super.key, required this.menuId, this.categoryId});

  final int menuId;
  final int? categoryId;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameEn = TextEditingController();
  final _nameAr = TextEditingController();
  bool _isActive = true;
  String? _localFilePath;
  String? _remoteImageUrl;
  bool _uploadingImage = false;
  bool _loading = false;
  bool _initialLoading = false;
  Map<String, dynamic>? _originalPayload;

  bool get _isEdit => widget.categoryId != null;

  @override
  void initState() {
    super.initState();
    attachLiveFormListeners([_nameEn, _nameAr], _onFormChanged);
    if (_isEdit) _loadCategory();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    detachLiveFormListeners([_nameEn, _nameAr], _onFormChanged);
    _nameEn.dispose();
    _nameAr.dispose();
    super.dispose();
  }

  Future<void> _loadCategory() async {
    setState(() => _initialLoading = true);
    try {
      final cat = await ref
          .read(categoriesRepositoryProvider)
          .fetchCategory(menuId: widget.menuId, categoryId: widget.categoryId!);
      _nameEn.text = cat.nameEn;
      _nameAr.text = cat.nameAr;
      _isActive = cat.isActive;
      _remoteImageUrl = cat.image;
      _originalPayload = _buildCategoryPayload(imageUrl: cat.image);
    } finally {
      if (mounted) setState(() => _initialLoading = false);
    }
  }

  Map<String, dynamic> _buildCategoryPayload({String? imageUrl}) {
    final url = (imageUrl ?? _remoteImageUrl)?.trim();
    return <String, dynamic>{
      'nameAr': _nameAr.text.trim(),
      'nameEn': _nameEn.text.trim(),
      'isActive': _isActive,
      if (url != null && url.isNotEmpty) 'image': url,
    };
  }

  Future<String?> _uploadImageFile(String filePath) async {
    final upload = await ref
        .read(uploadRepositoryProvider)
        .uploadFile(filePath: filePath, type: 'categories');
    final url = upload.url?.trim();
    if (url == null || url.isEmpty) {
      throw Exception('Upload did not return an image URL');
    }
    return url;
  }

  Future<void> _handleImagePicked(String? path) async {
    if (path == null) return;

    setState(() {
      _localFilePath = path;
      _remoteImageUrl = null;
      _uploadingImage = true;
    });

    try {
      final url = await _uploadImageFile(path);
      if (!mounted) return;
      setState(() {
        _remoteImageUrl = url;
        _localFilePath = null;
        _uploadingImage = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _uploadingImage = false);
        EnsmenuNotification.error(context, e.toString());
      }
    }
  }

  void _handleRemoveImage() {
    setState(() {
      _localFilePath = null;
      _remoteImageUrl = null;
    });
  }

  void _handleRemoteImageUrl(String url) {
    setState(() {
      _localFilePath = null;
      _remoteImageUrl = url;
      _uploadingImage = false;
    });
  }

  String _defaultImageSearchQuery() {
    return resolveImageSearchQuery(
      locale: ref.read(localeProvider),
      nameAr: _nameAr.text,
      nameEn: _nameEn.text,
    );
  }

  Future<String?> _openImageSearch() {
    final locale = ref.read(localeProvider);
    return PexelsImagePickerSheet.show(
      context,
      locale: locale,
      defaultQuery: _defaultImageSearchQuery(),
    );
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      String? imageUrl = _remoteImageUrl;

      if (_localFilePath != null) {
        imageUrl = await _uploadImageFile(_localFilePath!);
      }

      final payload = _buildCategoryPayload(imageUrl: imageUrl);

      int? savedCategoryId;
      if (_isEdit) {
        if (mutationPayloadEquals(payload, _originalPayload)) {
          savedCategoryId = widget.categoryId;
          if (mounted) context.pop(savedCategoryId);
          return;
        }
        await ref.read(categoriesRepositoryProvider).updateCategory(
              widget.menuId,
              widget.categoryId!,
              payload,
            );
        savedCategoryId = widget.categoryId;
      } else {
        savedCategoryId = await ref
            .read(categoriesRepositoryProvider)
            .createCategory(widget.menuId, payload);
      }

      refreshMenuOwnerData(ref, widget.menuId);

      if (mounted) context.pop(savedCategoryId);
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _hasInvalidEnglish => hasInvalidEnglishFieldValues([_nameEn.text]);

  bool _canSave(AppStrings s) {
    if (_loading || _uploadingImage || _hasInvalidEnglish) return false;
    return isFormFieldsValid([
      () => validateRequired(_nameAr.text, s.t('nameAr')),
      () => validateRequired(_nameEn.text, s.t('nameEn')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    if (_initialLoading) {
      return Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: EnsmenuLoadingScreen(message: s.t('loading'), compact: true),
      );
    }

    return FormScreenScaffold(
      title: _isEdit ? s.t('editCategoryTitle') : s.t('createCategoryTitle'),
      subtitle: s.t('categoryFormSubtitle'),
      fallbackRoute: '/menus/${widget.menuId}/categories',
      saveLabel: s.t('save'),
      onSave: _canSave(s) ? _submit : null,
      saveLoading: _loading,
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormSectionCard(
              title: s.t('categoryImage'),
              leadingIcon: Icons.image_outlined,
              child: PhotoPickerTile(
                locale: locale,
                localFilePath: _localFilePath,
                remoteImageUrl: _remoteImageUrl,
                isUploading: _uploadingImage,
                onImagePicked: _handleImagePicked,
                onRemove: _handleRemoveImage,
                onRemoteUrlPicked: _handleRemoteImageUrl,
                onSearchImages: _openImageSearch,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('generalInformation'),
              leadingIcon: Icons.label_outline_rounded,
              child: Column(
                children: [
                  AppTextFormField(
                    label: s.t('nameAr'),
                    controller: _nameAr,
                    required: true,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) => validateRequired(v, s.t('nameAr')),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFormField(
                    label: s.t('nameEn'),
                    controller: _nameEn,
                    required: true,
                    textCapitalization: TextCapitalization.sentences,
                    englishOnly: true,
                    englishInvalidMessage: s.t('englishFieldInvalid'),
                    validator: (v) => validateRequired(v, s.t('nameEn')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FormSectionCard(
              title: s.t('statusLabel'),
              leadingIcon: Icons.toggle_on_outlined,
              child: FormStatusSegment(
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                activeLabel: s.t('active'),
                inactiveLabel: s.t('inactive'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
