import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/image_search_query.dart';
import '../../../core/utils/mutation_payload.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/category.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../shared/widgets/pexels_image_picker_sheet.dart';
import '../../../shared/widgets/photo_picker_tile.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';
import '../../menus/menu_health/menu_owner_refresh.dart';
import '../utils/menu_item_options.dart';

class ItemFormScreen extends ConsumerStatefulWidget {
  const ItemFormScreen({super.key, required this.menuId, this.itemId});

  final int menuId;
  final int? itemId;

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameEn = TextEditingController();
  final _nameAr = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _descriptionAr = TextEditingController();
  final _price = TextEditingController();
  final _discountPercent = TextEditingController();
  List<CategoryModel> _categories = [];
  int? _categoryId;
  bool _isAvailable = true;
  ItemPriceMode _priceMode = ItemPriceMode.single;
  List<ItemSizeRow> _sizes = [];
  List<ItemVariantRow> _variants = [];
  String? _sizesError;
  String? _localFilePath;
  String? _remoteImageUrl;
  bool _uploadingImage = false;
  bool _loading = false;
  bool _initialLoading = false;
  String? _validationHint;
  Map<String, dynamic>? _originalPayload;

  bool get _isEdit => widget.itemId != null;

  @override
  void initState() {
    super.initState();
    attachLiveFormListeners([
      _nameEn,
      _nameAr,
      _descriptionEn,
      _descriptionAr,
      _price,
      _discountPercent,
    ], _onFormChanged);
    _init();
  }

  void _onFormChanged() {
    if (mounted) {
      setState(() {
        if (_validationHint != null) _validationHint = null;
      });
    }
  }

  void _touchFormState() {
    if (mounted) {
      setState(() {
        if (_validationHint != null) _validationHint = null;
      });
    }
  }

  @override
  void dispose() {
    detachLiveFormListeners([
      _nameEn,
      _nameAr,
      _descriptionEn,
      _descriptionAr,
      _price,
      _discountPercent,
    ], _onFormChanged);
    _nameEn.dispose();
    _nameAr.dispose();
    _descriptionEn.dispose();
    _descriptionAr.dispose();
    _price.dispose();
    _discountPercent.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() => _initialLoading = true);
    final locale = ref.read(localeProvider);
    try {
      final cats = await ref
          .read(categoriesRepositoryProvider)
          .fetchCategories(
            menuId: widget.menuId,
            page: 1,
            limit: 500,
            locale: locale,
          );
      _categories = cats.categories;
      if (_isEdit) {
        final item = await ref
            .read(itemsRepositoryProvider)
            .fetchItem(
              menuId: widget.menuId,
              itemId: widget.itemId!,
              locale: locale,
            );
        _nameEn.text = item.nameEn;
        _nameAr.text = item.nameAr;
        _descriptionEn.text = item.descriptionEn ?? '';
        _descriptionAr.text = item.descriptionAr ?? '';
        _price.text = item.price.toString();
        _discountPercent.text = item.discountPercent?.toString() ?? '';
        _categoryId = item.categoryId;
        _isAvailable = item.isAvailable;
        _remoteImageUrl = item.image;
        if (item.sizes.isNotEmpty) {
          _priceMode = ItemPriceMode.multiple;
          _sizes = itemSizesFromModel(item.sizes);
        } else {
          _priceMode = ItemPriceMode.single;
          _sizes = [];
        }
        _variants = itemVariantsFromModel(item.variants);
        _originalPayload = _currentItemPayload(imageUrl: item.image);
      }
    } finally {
      if (mounted) setState(() => _initialLoading = false);
    }
  }

  Map<String, dynamic> _currentItemPayload({String? imageUrl}) {
    return buildItemSavePayload(
      nameAr: _nameAr.text,
      nameEn: _nameEn.text,
      descriptionAr: _descriptionAr.text,
      descriptionEn: _descriptionEn.text,
      categoryId: _categoryId,
      priceMode: _priceMode,
      singlePriceText: _price.text,
      sizes: _sizes,
      variants: _variants,
      discountPercentText: _discountPercent.text,
      isAvailable: _isAvailable,
      imageUrl: imageUrl ?? _remoteImageUrl,
    );
  }

  Future<String?> _uploadImageFile(String filePath) async {
    final upload = await ref
        .read(uploadRepositoryProvider)
        .uploadFile(filePath: filePath, type: 'menu-items');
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

  void _setPriceMode(ItemPriceMode mode) {
    _touchFormState();
    setState(() {
      _priceMode = mode;
      _sizesError = null;
      if (mode == ItemPriceMode.single) {
        _sizes = [];
      } else if (_sizes.isEmpty) {
        _sizes = [ItemSizeRow.create()];
      }
    });
  }

  void _addSizeRow() {
    FocusManager.instance.primaryFocus?.unfocus();
    _touchFormState();
    setState(() {
      _sizes = [..._sizes, ItemSizeRow.create()];
      _sizesError = null;
    });
  }

  void _updateSizeRow(String id, ItemSizeRow Function(ItemSizeRow) update) {
    _touchFormState();
    setState(() {
      _sizes = _sizes.map((row) => row.id == id ? update(row) : row).toList();
      _sizesError = null;
    });
  }

  void _removeSizeRow(String id) {
    FocusManager.instance.primaryFocus?.unfocus();
    _touchFormState();
    setState(() {
      final next = _sizes.where((row) => row.id != id).toList();
      _sizes = next.isEmpty ? [ItemSizeRow.create()] : next;
      _sizesError = null;
    });
  }

  void _addVariantRow() {
    FocusManager.instance.primaryFocus?.unfocus();
    _touchFormState();
    setState(() {
      _variants = [..._variants, ItemVariantRow.create()];
    });
  }

  void _updateVariantRow(
    String id,
    ItemVariantRow Function(ItemVariantRow) update,
  ) {
    _touchFormState();
    setState(() {
      _variants = _variants
          .map((row) => row.id == id ? update(row) : row)
          .toList();
    });
  }

  void _removeVariantRow(String id) {
    FocusManager.instance.primaryFocus?.unfocus();
    _touchFormState();
    setState(() {
      _variants = _variants.where((row) => row.id != id).toList();
    });
  }

  bool _validatePricing(AppStrings s) {
    final sizesError = validateSizes(
      mode: _priceMode,
      sizes: _sizes,
      nameArRequired: s.t('itemNameArRequired'),
      nameEnRequired: s.t('itemNameEnRequired'),
      priceRequired: s.t('itemPriceRequired'),
      sizesRequired: s.t('itemSizesRequired'),
    );
    if (sizesError != null) {
      setState(() => _sizesError = sizesError);
      return false;
    }

    final variantsError = validateVariants(
      variants: _variants,
      nameArRequired: s.t('itemNameArRequired'),
      nameEnRequired: s.t('itemNameEnRequired'),
      priceRequired: s.t('itemPriceRequired'),
    );
    if (variantsError != null) {
      EnsmenuNotification.error(context, variantsError);
      return false;
    }

    setState(() => _sizesError = null);
    return true;
  }

  Future<void> _submit() async {
    if (_loading) return;
    final s = AppStrings(ref.read(localeProvider));
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      EnsmenuNotification.warning(context, s.t('categoryRequired'));
      return;
    }
    if (!_validatePricing(s)) return;

    setState(() => _loading = true);
    try {
      String? imageUrl = _remoteImageUrl;

      if (_localFilePath != null) {
        imageUrl = await _uploadImageFile(_localFilePath!);
      }

      final payload = _currentItemPayload(imageUrl: imageUrl);

      int? savedItemId;
      if (_isEdit) {
        if (mutationPayloadEquals(payload, _originalPayload)) {
          savedItemId = widget.itemId;
          if (mounted) context.pop(savedItemId);
          return;
        }
        await ref.read(itemsRepositoryProvider).updateItem(
              widget.menuId,
              widget.itemId!,
              payload,
            );
        savedItemId = widget.itemId;
      } else {
        savedItemId = await ref
            .read(itemsRepositoryProvider)
            .createItem(widget.menuId, payload);
      }

      refreshMenuOwnerData(ref, widget.menuId);

      if (mounted) context.pop(savedItemId);
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _hasInvalidEnglish =>
      hasInvalidEnglishFieldValues([_nameEn.text, _descriptionEn.text]);

  String? _firstSaveBlocker(AppStrings s) {
    if (_loading || _uploadingImage) return null;
    if (_hasInvalidEnglish) return s.t('englishFieldInvalid');
    final checks = <String? Function()>[
      () => validateRequired(_nameAr.text, s.t('nameAr')),
      () => validateRequired(_nameEn.text, s.t('nameEn')),
      () => _categoryId == null ? s.t('categoryRequired') : null,
    ];
    if (_priceMode == ItemPriceMode.single) {
      checks.add(() {
        final n = double.tryParse(_price.text.trim());
        if (n == null || n < 0) return s.t('itemPriceRequired');
        return null;
      });
    } else {
      checks.add(
        () => validateSizes(
          mode: _priceMode,
          sizes: _sizes,
          nameArRequired: s.t('itemNameArRequired'),
          nameEnRequired: s.t('itemNameEnRequired'),
          priceRequired: s.t('itemPriceRequired'),
          sizesRequired: s.t('itemSizesRequired'),
        ),
      );
    }
    checks.add(
      () => validateVariants(
        variants: _variants,
        nameArRequired: s.t('itemNameArRequired'),
        nameEnRequired: s.t('itemNameEnRequired'),
        priceRequired: s.t('itemPriceRequired'),
      ),
    );
    for (final check in checks) {
      final message = check();
      if (message != null) return message;
    }
    return null;
  }

  void _handleSavePressed() {
    FocusManager.instance.primaryFocus?.unfocus();
    final s = AppStrings(ref.read(localeProvider));
    final blocker = _firstSaveBlocker(s);
    if (blocker != null) {
      setState(() => _validationHint = blocker);
      if (_priceMode == ItemPriceMode.multiple) {
        final sizesError = validateSizes(
          mode: _priceMode,
          sizes: _sizes,
          nameArRequired: s.t('itemNameArRequired'),
          nameEnRequired: s.t('itemNameEnRequired'),
          priceRequired: s.t('itemPriceRequired'),
          sizesRequired: s.t('itemSizesRequired'),
        );
        if (sizesError != null) {
          setState(() => _sizesError = sizesError);
        }
      }
      return;
    }
    setState(() => _validationHint = null);
    _submit();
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
      title: _isEdit ? s.t('editItemTitle') : s.t('createItemTitle'),
      subtitle: s.t('itemFormSubtitle'),
      fallbackRoute: '/menus/${widget.menuId}/items',
      saveLabel: s.t('save'),
      onSave: _loading || _uploadingImage ? null : _handleSavePressed,
      saveLoading: _loading,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormSectionCard(
                  title: s.t('itemImage'),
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
                  leadingIcon: Icons.restaurant_menu_outlined,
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
                      const SizedBox(height: AppSpacing.sm),
                      AppTextFormField(
                        label: s.t('descriptionAr'),
                        controller: _descriptionAr,
                        maxLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppTextFormField(
                        label: s.t('descriptionEn'),
                        controller: _descriptionEn,
                        maxLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        englishOnly: true,
                        englishInvalidMessage: s.t('englishFieldInvalid'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _CategoryDropdown(
                        label: s.t('category'),
                        value: _categoryId,
                        categories: _categories,
                        locale: locale,
                        onChanged: (v) => setState(() {
                          _categoryId = v;
                          _validationHint = null;
                        }),
                        validator: (v) =>
                            v == null ? s.t('categoryRequired') : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FormSectionCard(
                  title: s.t('pricingSection'),
                  leadingIcon: Icons.payments_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PriceModeSegment(
                        mode: _priceMode,
                        singleLabel: s.t('itemOneSize'),
                        multipleLabel: s.t('itemMultipleSizes'),
                        onChanged: _setPriceMode,
                      ),
                      if (_priceMode == ItemPriceMode.single) ...[
                        const SizedBox(height: AppSpacing.md),
                        AppTextFormField(
                          label: s.t('price'),
                          controller: _price,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          required: true,
                          validator: (v) {
                            final n = double.tryParse(v ?? '');
                            if (n == null || n < 0) {
                              return s.t('itemPriceRequired');
                            }
                            return null;
                          },
                        ),
                      ],
                      if (_priceMode == ItemPriceMode.multiple) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          s.t('itemSizesSectionTitle'),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.pageBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _OptionSectionHeader(
                                count: _sizes.length,
                                addLabel: s.t('itemAddSize'),
                                onAdd: _addSizeRow,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              ...List.generate(_sizes.length, (index) {
                                final row = _sizes[index];
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: index < _sizes.length - 1 ? 8 : 0,
                                  ),
                                  child: _CompactOptionRowCard(
                                    key: ValueKey(row.id),
                                    index: index + 1,
                                    indexLabel: s.t('itemSizeRowTitle'),
                                    nameArLabel: s.t('itemSizeNameAr'),
                                    nameEnLabel: s.t('itemSizeNameEn'),
                                    priceLabel: s.t('price'),
                                    row: row,
                                    s: s,
                                    onChanged: (patch) =>
                                        _updateSizeRow(row.id, (current) {
                                          if (patch.nameAr != null) {
                                            current.nameAr = patch.nameAr!;
                                          }
                                          if (patch.nameEn != null) {
                                            current.nameEn = patch.nameEn!;
                                          }
                                          if (patch.price != null) {
                                            current.price = patch.price!;
                                          }
                                          return current;
                                        }),
                                    onRemove: () => _removeSizeRow(row.id),
                                  ),
                                );
                              }),
                              if (_sizesError != null) ...[
                                const SizedBox(height: 8),
                                _InlineFormError(message: _sizesError!),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Divider(color: AppColors.border.withValues(alpha: 0.8)),
                      const SizedBox(height: AppSpacing.sm),
                      AppTextFormField(
                        label: s.t('discountPercentLabel'),
                        controller: _discountPercent,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FormSectionCard(
                  title: s.t('itemCurrentlyAvailable'),
                  subtitle: s.t('itemAvailableToOrderNow'),
                  leadingIcon: Icons.toggle_on_outlined,
                  child: FormStatusSegment(
                    value: _isAvailable,
                    onChanged: (v) => setState(() {
                      _isAvailable = v;
                      _validationHint = null;
                    }),
                    activeLabel: s.t('available'),
                    inactiveLabel: s.t('unavailable'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FormSectionCard(
            title: s.t('itemAddOns'),
            subtitle: s.t('itemAddOnsHint'),
            leadingIcon: Icons.add_box_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OptionSectionHeader(
                  count: _variants.length,
                  addLabel: s.t('itemAddVariant'),
                  onAdd: _addVariantRow,
                ),
                if (_variants.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ...List.generate(_variants.length, (index) {
                    final row = _variants[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index < _variants.length - 1 ? 8 : 0,
                      ),
                      child: _CompactVariantRowCard(
                        key: ValueKey(row.id),
                        index: index + 1,
                        indexLabel: s.t('itemVariantRowTitle'),
                        labelArField: s.t('itemVariantLabelAr'),
                        labelEnField: s.t('itemVariantLabelEn'),
                        priceLabel: s.t('price'),
                        row: row,
                        s: s,
                        onChanged: (patch) =>
                            _updateVariantRow(row.id, (current) {
                              if (patch.labelAr != null) {
                                current.labelAr = patch.labelAr!;
                              }
                              if (patch.labelEn != null) {
                                current.labelEn = patch.labelEn!;
                              }
                              if (patch.price != null) {
                                current.price = patch.price!;
                              }
                              return current;
                            }),
                        onRemove: () => _removeVariantRow(row.id),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          if (_validationHint != null) ...[
            const SizedBox(height: AppSpacing.md),
            _InlineFormError(message: _validationHint!),
          ],
        ],
      ),
    );
  }
}

class _PriceModeSegment extends StatelessWidget {
  const _PriceModeSegment({
    required this.mode,
    required this.singleLabel,
    required this.multipleLabel,
    required this.onChanged,
  });

  final ItemPriceMode mode;
  final String singleLabel;
  final String multipleLabel;
  final ValueChanged<ItemPriceMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PriceModeOption(
              label: singleLabel,
              selected: mode == ItemPriceMode.single,
              onTap: () => onChanged(ItemPriceMode.single),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _PriceModeOption(
              label: multipleLabel,
              selected: mode == ItemPriceMode.multiple,
              onTap: () => onChanged(ItemPriceMode.multiple),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceModeOption extends StatelessWidget {
  const _PriceModeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.background : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: selected
                ? Border.all(
                    color: AppColors.accentPurple.withValues(alpha: 0.25),
                  )
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected
                  ? AppColors.accentPurple
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionSectionHeader extends StatelessWidget {
  const _OptionSectionHeader({
    required this.count,
    required this.addLabel,
    required this.onAdd,
  });

  final int count;
  final String addLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (count > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.softPurple,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.accentPurple,
              ),
            ),
          ),
        const Spacer(),
        Material(
          color: AppColors.accentPurple.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: AppColors.accentPurple,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    addLabel,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentPurple,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineFormError extends StatelessWidget {
  const _InlineFormError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.error.withValues(alpha: 0.9),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RowFieldPatch {
  const _RowFieldPatch({this.nameAr, this.nameEn, this.price});

  final String? nameAr;
  final String? nameEn;
  final String? price;
}

class _CompactOptionRowCard extends StatefulWidget {
  const _CompactOptionRowCard({
    super.key,
    required this.index,
    required this.indexLabel,
    required this.nameArLabel,
    required this.nameEnLabel,
    required this.priceLabel,
    required this.row,
    required this.s,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final String indexLabel;
  final String nameArLabel;
  final String nameEnLabel;
  final String priceLabel;
  final ItemSizeRow row;
  final AppStrings s;
  final ValueChanged<_RowFieldPatch> onChanged;
  final VoidCallback onRemove;

  @override
  State<_CompactOptionRowCard> createState() => _CompactOptionRowCardState();
}

class _CompactOptionRowCardState extends State<_CompactOptionRowCard> {
  late final TextEditingController _nameAr;
  late final TextEditingController _nameEn;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _nameAr = TextEditingController(text: widget.row.nameAr);
    _nameEn = TextEditingController(text: widget.row.nameEn);
    _price = TextEditingController(text: widget.row.price);
  }

  @override
  void dispose() {
    _nameAr.dispose();
    _nameEn.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${widget.indexLabel} ${widget.index}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: widget.onRemove,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSubtle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextFormField(
                  label: widget.nameArLabel,
                  controller: _nameAr,
                  required: true,
                  onChanged: (v) => widget.onChanged(_RowFieldPatch(nameAr: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppTextFormField(
                  label: widget.nameEnLabel,
                  controller: _nameEn,
                  required: true,
                  englishOnly: true,
                  englishInvalidMessage: widget.s.t('englishFieldInvalid'),
                  onChanged: (v) => widget.onChanged(_RowFieldPatch(nameEn: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppTextFormField(
            label: widget.priceLabel,
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            required: true,
            onChanged: (v) => widget.onChanged(_RowFieldPatch(price: v)),
          ),
        ],
      ),
    );
  }
}

class _VariantFieldPatch {
  const _VariantFieldPatch({this.labelAr, this.labelEn, this.price});

  final String? labelAr;
  final String? labelEn;
  final String? price;
}

class _CompactVariantRowCard extends StatefulWidget {
  const _CompactVariantRowCard({
    super.key,
    required this.index,
    required this.indexLabel,
    required this.labelArField,
    required this.labelEnField,
    required this.priceLabel,
    required this.row,
    required this.s,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final String indexLabel;
  final String labelArField;
  final String labelEnField;
  final String priceLabel;
  final ItemVariantRow row;
  final AppStrings s;
  final ValueChanged<_VariantFieldPatch> onChanged;
  final VoidCallback onRemove;

  @override
  State<_CompactVariantRowCard> createState() => _CompactVariantRowCardState();
}

class _CompactVariantRowCardState extends State<_CompactVariantRowCard> {
  late final TextEditingController _labelAr;
  late final TextEditingController _labelEn;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _labelAr = TextEditingController(text: widget.row.labelAr);
    _labelEn = TextEditingController(text: widget.row.labelEn);
    _price = TextEditingController(text: widget.row.price);
  }

  @override
  void dispose() {
    _labelAr.dispose();
    _labelEn.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${widget.indexLabel} ${widget.index}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: widget.onRemove,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSubtle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextFormField(
                  label: widget.labelArField,
                  controller: _labelAr,
                  required: true,
                  onChanged: (v) =>
                      widget.onChanged(_VariantFieldPatch(labelAr: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppTextFormField(
                  label: widget.labelEnField,
                  controller: _labelEn,
                  required: true,
                  englishOnly: true,
                  englishInvalidMessage: widget.s.t('englishFieldInvalid'),
                  onChanged: (v) =>
                      widget.onChanged(_VariantFieldPatch(labelEn: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppTextFormField(
            label: widget.priceLabel,
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            required: true,
            onChanged: (v) => widget.onChanged(_VariantFieldPatch(price: v)),
          ),
        ],
      ),
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.label,
    required this.value,
    required this.categories,
    required this.locale,
    required this.onChanged,
    this.validator,
  });

  final String label;
  final int? value;
  final List<CategoryModel> categories;
  final String locale;
  final ValueChanged<int?> onChanged;
  final FormFieldValidator<int>? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.background,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              borderSide: const BorderSide(color: AppColors.borderStrong),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              borderSide: const BorderSide(
                color: AppColors.accentPurple,
                width: 1.5,
              ),
            ),
          ),
          items: categories
              .map(
                (c) => DropdownMenuItem(
                  value: c.id,
                  child: Text(
                    c.localizedName(locale),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }
}
