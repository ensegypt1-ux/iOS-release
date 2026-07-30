import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/english_field_validation.dart';
import '../../../core/utils/image_search_query.dart';
import '../../../core/utils/price_input_utils.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/dashboard/catalog_list_cards.dart';
import '../../../shared/widgets/ens_network_image.dart';
import '../../../shared/widgets/pexels_image_picker_sheet.dart';
import '../../../theme/app_theme.dart';
import '../data/import_category_utils.dart';
import '../data/import_confirm_summary.dart';
import '../data/import_draft_save_utils.dart';
import '../data/import_duplicate_utils.dart';
import '../data/import_issue_utils.dart';
import '../data/import_save_plan.dart';
import '../data/import_validation.dart';
import '../data/import_snapshot.dart';
import '../widgets/import_confirm_dialog.dart';
import '../data/menu_import_repository.dart';

const _emptyTitlePlaceholder = '\u2014';

String _importReadySummaryText(AppStrings s, ImportReviewSummary summary) {
  return s
      .t('importReadySummary')
      .replaceAll('{cats}', '${summary.categoryCount}')
      .replaceAll('{items}', '${summary.readyItems}');
}

class ImportReviewPanel extends StatefulWidget {
  const ImportReviewPanel({
    super.key,
    required this.categories,
    required this.locale,
    required this.menuName,
    required this.menuCurrency,
    this.menuSnapshot,
    required this.onChanged,
    required this.onSave,
    required this.saving,
  });

  final List<ImportReviewCategory> categories;
  final String locale;
  final String menuName;
  final String menuCurrency;
  final MenuSnapshot? menuSnapshot;
  final VoidCallback onChanged;
  final Future<void> Function() onSave;
  final bool saving;

  @override
  State<ImportReviewPanel> createState() => ImportReviewPanelState();
}

class ImportReviewPanelState extends State<ImportReviewPanel> {
  final _scrollController = ScrollController();
  final _categoryKeys = <String, GlobalKey>{};
  final _itemKeys = <String, GlobalKey>{};

  String? _expandedCategoryId;
  final _expandedItemIds = <String>{};
  bool _expandAll = false;

  bool get _isRtl => widget.locale == 'ar';

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyForCategory(String id) =>
      _categoryKeys.putIfAbsent(id, GlobalKey.new);

  GlobalKey _keyForItem(String id) => _itemKeys.putIfAbsent(id, GlobalKey.new);

  ImportReviewSummary get _summary =>
      buildImportReviewSummary(widget.categories);

  void _toggleCategory(String id) {
    setState(() {
      if (_expandAll) _expandAll = false;
      _expandedCategoryId = _expandedCategoryId == id ? null : id;
    });
  }

  Future<void> _confirmDeleteCategory(ImportReviewCategory cat) async {
    final s = AppStrings(widget.locale);
    final title = _isRtl
        ? (cat.nameAr.isNotEmpty ? cat.nameAr : cat.nameEn)
        : (cat.nameEn.isNotEmpty ? cat.nameEn : cat.nameAr);
    final activeItems = cat.items.where((i) => !i.isRemoved).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('deleteCategory')),
        content: Text(
          activeItems > 0
              ? '${s.t('confirmDelete')} «${title.isEmpty ? _emptyTitlePlaceholder : title}»\n'
                  '${s.t('importDeleteCategoryItemsNote').replaceAll('{count}', '$activeItems')}'
              : '${s.t('confirmDelete')} «${title.isEmpty ? _emptyTitlePlaceholder : title}»',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _removeCategory(cat);
  }

  void _removeCategory(ImportReviewCategory cat) {
    cat.isRemoved = true;
    for (final item in cat.items) {
      item.isRemoved = true;
      _expandedItemIds.remove(item.id);
    }
    if (_expandedCategoryId == cat.id) {
      _expandedCategoryId = null;
    }
    annotateImportDuplicates(
      categories: widget.categories,
      snapshot: widget.menuSnapshot,
    );
    widget.onChanged();
    setState(() {});
  }

  void _setExpandAll(bool value) {
    setState(() {
      _expandAll = value;
      _expandedCategoryId = null;
      if (!value) _expandedItemIds.clear();
    });
  }

  void _toggleItem(String id) {
    setState(() {
      if (_expandedItemIds.contains(id)) {
        _expandedItemIds.remove(id);
      } else {
        _expandedItemIds.add(id);
      }
    });
  }

  Future<void> _scrollTo(GlobalKey key) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final ctx = key.currentContext;
    if (ctx == null || !ctx.mounted) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.1,
    );
  }

  void _openIssue(ImportIssue issue) {
    setState(() {
      _expandAll = false;
      _expandedCategoryId = issue.categoryId;
      if (issue.itemId != null) _expandedItemIds.add(issue.itemId!);
    });
    widget.onChanged();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = issue.itemId != null
          ? _keyForItem(issue.itemId!)
          : _keyForCategory(issue.categoryId);
      _scrollTo(key);
    });
  }

  Future<void> _pickImage({
    required String defaultQuery,
    required void Function(String url) onPicked,
  }) async {
    final url = await PexelsImagePickerSheet.show(
      context,
      locale: widget.locale,
      defaultQuery: defaultQuery,
    );
    if (url != null) onPicked(url);
  }

  void openIssue(ImportIssue issue) => _openIssue(issue);

  Future<void> _handleSave() async {
    final readiness = evaluateImportSaveReadiness(widget.categories);
    final plan = buildImportSavePlan(widget.categories);


    if (!readiness.canSave) {
      return;
    }

    final confirmSummary = buildImportConfirmSummary(
      categories: widget.categories,
      menuCurrency: widget.menuCurrency,
      menuName: widget.menuName,
      unknownMenuLabel: AppStrings(widget.locale).t('importUnknownMenu'),
      locale: widget.locale,
      snapshot: widget.menuSnapshot,
    );

    if (!mounted) return;
    final result = await ImportConfirmDialog.show(
      context,
      summary: confirmSummary,
      locale: widget.locale,
    );
    if (result == null || result.action == ImportConfirmAction.cancelled) {
      return;
    }

    if (result.action == ImportConfirmAction.reviewProblems &&
        confirmSummary.firstProblemIssue != null) {
      _openIssue(confirmSummary.firstProblemIssue!);
      return;
    }
    if (result.action == ImportConfirmAction.reviewDuplicates &&
        confirmSummary.firstDuplicateIssue != null) {
      _openIssue(confirmSummary.firstDuplicateIssue!);
      return;
    }
    if (result.action == ImportConfirmAction.reviewFirst) {
      final issue = confirmSummary.firstProblemIssue ??
          confirmSummary.firstDuplicateIssue;
      if (issue != null) {
        _openIssue(issue);
      }
      return;
    }

    if (result.duplicateChoice != null) {
      applyDuplicateBulkAction(widget.categories, result.duplicateChoice!);
      widget.onChanged();
      setState(() {});
    }

    if (result.action != ImportConfirmAction.confirmed) return;

    if (plan.bulkCategories.isEmpty && plan.existingCategoryItems.isEmpty) {
      return;
    }

    await widget.onSave();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.locale);
    final summary = _summary;
    final saveReadiness = evaluateImportSaveReadiness(widget.categories);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              _ReadySummaryCard(summary: summary, s: s),
              const SizedBox(height: AppSpacing.sm),
              if (summary.totalIssues > 0)
                _IssuesSummaryCard(
                  summary: summary,
                  s: s,
                  onIssueTap: _openIssue,
                ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text(
                    s.t('importReviewTitle'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _setExpandAll(true),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      s.t('importExpandAll'),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _setExpandAll(false),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      s.t('importCollapseAll'),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ...widget.categories.where((c) => !c.isRemoved).map(_buildCategory),
              OutlinedButton.icon(
                onPressed: () {
                  widget.categories.add(
                    ImportReviewCategory(
                      id: 'cat-${widget.categories.length}',
                      nameAr: '',
                      nameEn: '',
                    ),
                  );
                  widget.onChanged();
                  setState(() {});
                },
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(s.t('importAddCategory')),
              ),
            ],
          ),
        ),
        _StickySaveBar(
          summary: summary,
          saving: widget.saving,
          canSave: saveReadiness.canSave,
          disableReasonKey: saveReadiness.disableReasonKey,
          onSave: _handleSave,
          s: s,
        ),
      ],
    );
  }

  String? _matchedCategoryLabel(ImportReviewCategory cat) {
    final snapshot = widget.menuSnapshot;
    if (cat.matchedCategoryId == null || snapshot == null) return null;
    for (final existing in snapshot.categories) {
      if (existing.id == cat.matchedCategoryId) {
        return snapshotCategoryDisplayName(
          existing,
          locale: widget.locale,
        );
      }
    }
    return matchedCategoryDisplayName(cat, locale: widget.locale);
  }

  Widget _buildCategory(ImportReviewCategory cat) {
    final s = AppStrings(widget.locale);
    final expanded = _expandAll || _expandedCategoryId == cat.id;
    final issueCount = categoryIssueScore(cat);
    final title = _isRtl
        ? (cat.nameAr.isNotEmpty ? cat.nameAr : cat.nameEn)
        : (cat.nameEn.isNotEmpty ? cat.nameEn : cat.nameAr);
    final activeItems =
        cat.items.where((i) => !i.isRemoved).length;

    return Container(
      key: _keyForCategory(cat.id),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: issueCount > 0
              ? const Color(0xFFFDE68A)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _toggleCategory(cat.id),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            expanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: AppColors.textSubtle,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title.isEmpty ? _emptyTitlePlaceholder : title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$activeItems ${s.t('importReviewItems')}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSubtle,
                                  ),
                                ),
                                if (cat.matchedCategoryId != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    s
                                        .t('importCategoryMatchedExisting')
                                        .replaceAll(
                                          '{name}',
                                          _matchedCategoryLabel(cat) ?? title,
                                        ),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (issueCount > 0) ...[
                            const SizedBox(width: 6),
                            _Badge(
                              label: '$issueCount',
                              color: const Color(0xFFFEF3C7),
                              textColor: const Color(0xFFB45309),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                CatalogIconButton(
                  icon: Icons.delete_outline_rounded,
                  onPressed: () => _confirmDeleteCategory(cat),
                  destructive: true,
                ),
              ],
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  if (cat.matchedCategoryId != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Text(
                        s
                            .t('importCategoryMatchedExisting')
                            .replaceAll(
                              '{name}',
                              _matchedCategoryLabel(cat) ?? title,
                            ),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: _CompactField(
                          label: s.t('importNameAr'),
                          value: cat.nameAr,
                          onChanged: (v) {
                            cat.nameAr = v;
                            annotateImportDuplicates(
                              categories: widget.categories,
                              snapshot: widget.menuSnapshot,
                            );
                            widget.onChanged();
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactField(
                          label: s.t('importNameEn'),
                          value: cat.nameEn,
                          englishOnly: true,
                          englishInvalidMessage: s.t('englishFieldInvalid'),
                          onChanged: (v) {
                            cat.nameEn = v;
                            annotateImportDuplicates(
                              categories: widget.categories,
                              snapshot: widget.menuSnapshot,
                            );
                            widget.onChanged();
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  ...cat.items.where((i) => !i.isRemoved).map(
                        (item) => _buildItem(cat, item),
                      ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => _addItem(cat),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                      label: Text(
                        s.t('importAddItem'),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItem(ImportReviewCategory cat, ImportReviewItem item) {
    final s = AppStrings(widget.locale);
    final expanded = _expandAll || _expandedItemIds.contains(item.id);
    final title = _isRtl
        ? (item.nameAr.isNotEmpty ? item.nameAr : item.nameEn)
        : (item.nameEn.isNotEmpty ? item.nameEn : item.nameAr);
    final priceText = itemDisplayPrice(item);
    final hasVariants = item.variants.isNotEmpty;
    final hasIssue = item.nameAr.trim().isEmpty ||
        item.nameEn.trim().isEmpty ||
        itemHasMissingPrice(item) ||
        item.duplicateMeta != null;

    return Container(
      key: _keyForItem(item.id),
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasIssue
              ? const Color(0xFFFDE68A)
              : AppColors.border.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleItem(item.id),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: EnsNetworkImage(
                        imageUrl: item.imageUrl,
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        placeholder: const SizedBox(
                          width: 32,
                          height: 32,
                        ),
                      ),
                    ),
                  if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                    const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.isEmpty ? _emptyTitlePlaceholder : title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        if (hasVariants)
                          Text(
                            '${item.variants.length} ${s.t('importVariantCount')}',
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.textSubtle,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (priceText != null)
                    _PriceText(
                      amount: priceText,
                      currency: widget.menuCurrency,
                    ),
                  if (item.duplicateMeta != null) ...[
                    const SizedBox(width: 4),
                    _Badge(
                      label: s.t('importDuplicate'),
                      color: const Color(0xFFEDE9FE),
                      textColor: AppColors.accentPurple,
                    ),
                  ],
                  if (itemHasMissingPrice(item)) ...[
                    const SizedBox(width: 4),
                    _Badge(
                      label: s.t('importMissingPrice'),
                      color: const Color(0xFFFEF3C7),
                      textColor: const Color(0xFFB45309),
                    ),
                  ],
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: AppColors.textSubtle,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ItemImageButton(
                        imageUrl: item.imageUrl,
                        onSearch: () async {
                          await _pickImage(
                            defaultQuery: resolveImageSearchQuery(
                              locale: widget.locale,
                              nameAr: item.nameAr,
                              nameEn: item.nameEn,
                            ),
                            onPicked: (url) {
                              item.imageUrl = url;
                              widget.onChanged();
                              setState(() {});
                            },
                          );
                        },
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _CompactField(
                                    label: s.t('importNameAr'),
                                    value: item.nameAr,
                                    onChanged: (v) {
                                      item.nameAr = v;
                                      annotateImportDuplicates(
                                        categories: widget.categories,
                                        snapshot: widget.menuSnapshot,
                                      );
                                      widget.onChanged();
                                      setState(() {});
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _CompactField(
                                    label: s.t('importNameEn'),
                                    value: item.nameEn,
                                    englishOnly: true,
                                    englishInvalidMessage:
                                        s.t('englishFieldInvalid'),
                                    onChanged: (v) {
                                      item.nameEn = v;
                                      annotateImportDuplicates(
                                        categories: widget.categories,
                                        snapshot: widget.menuSnapshot,
                                      );
                                      widget.onChanged();
                                      setState(() {});
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _CompactTextArea(
                    label: s.t('importDescriptionAr'),
                    value: item.descriptionAr ?? '',
                    onChanged: (v) {
                      item.descriptionAr = v;
                      widget.onChanged();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  _CompactTextArea(
                    label: s.t('importDescriptionEn'),
                    value: item.descriptionEn ?? '',
                    englishOnly: true,
                    englishInvalidMessage: s.t('englishFieldInvalid'),
                    onChanged: (v) {
                      item.descriptionEn = v;
                      widget.onChanged();
                      setState(() {});
                    },
                  ),
                  if (item.variants.isEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 108,
                          child: _ImportPriceField(
                            label: s.t('importPrice'),
                            price: item.price,
                            currency: widget.menuCurrency,
                            invalidMessage: s.t('importPriceMustBeNumber'),
                            highlightMissing: item.price == null,
                            onPriceChanged: (price) {
                              item.price = price;
                              annotateImportDuplicates(
                                categories: widget.categories,
                              );
                              widget.onChanged();
                              setState(() {});
                            },
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(top: 22),
                          child: Switch(
                            value: item.isAvailable,
                            onChanged: (v) {
                              item.isAvailable = v;
                              widget.onChanged();
                              setState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    Text(
                      s.t('importVariantLabel'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...item.variants.map(
                      (variant) => _buildVariantRow(cat, item, variant),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _addVariant(item),
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                        label: Text(
                          s.t('importAddVariant'),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      const Spacer(),
                      if (item.variants.isEmpty)
                        Switch(
                          value: item.isAvailable,
                          onChanged: (v) {
                            item.isAvailable = v;
                            widget.onChanged();
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                  if (item.duplicateMeta != null) ...[
                    const SizedBox(height: 8),
                    _DuplicateActions(
                      s: s,
                      meta: item.duplicateMeta!,
                      onChanged: (resolution) {
                        item.duplicateMeta!.resolution = resolution;
                        if (resolution == ImportDuplicateResolution.skip) {
                          item.isRemoved = true;
                        }
                        widget.onChanged();
                        setState(() {});
                      },
                    ),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () {
                        item.isRemoved = true;
                        annotateImportDuplicates(
                          categories: widget.categories,
                          snapshot: widget.menuSnapshot,
                        );
                        widget.onChanged();
                        setState(() {});
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: Text(
                        s.t('delete'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariantRow(
    ImportReviewCategory cat,
    ImportReviewItem item,
    ImportReviewVariant variant,
  ) {
    final s = AppStrings(widget.locale);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: _CompactField(
              label: s.t('importVariantLabel'),
              value: variant.label,
              onChanged: (v) {
                variant.label = v;
                variant.labelAr = v;
                variant.labelEn = v;
                widget.onChanged();
                setState(() {});
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: _ImportPriceField(
              label: s.t('importPrice'),
              price: variant.price,
              currency: widget.menuCurrency,
              invalidMessage: s.t('importPriceMustBeNumber'),
              highlightMissing: variant.price == null,
              onPriceChanged: (price) {
                variant.price = price;
                widget.onChanged();
                setState(() {});
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: IconButton(
              onPressed: () => _removeVariant(item, variant.id),
              icon: const Icon(Icons.close_rounded, size: 16),
              color: AppColors.textSubtle,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
          ),
        ],
      ),
    );
  }

  void _addItem(ImportReviewCategory cat) {
    final index = nextImportItemIndex(cat);
    final item = createEmptyItem(cat.id, index);
    setState(() {
      cat.items = [...cat.items, item];
      _expandAll = false;
      _expandedCategoryId = cat.id;
      _expandedItemIds.add(item.id);
    });
    annotateImportDuplicates(
      categories: widget.categories,
      snapshot: widget.menuSnapshot,
    );
    widget.onChanged();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollTo(_keyForItem(item.id));
    });
  }

  void _addVariant(ImportReviewItem item) {
    setState(() {
      if (item.variants.isEmpty && item.price != null) {
        item.price = null;
      }
      item.variants.add(
        createEmptyVariant(item.id, item.variants.length),
      );
    });
    widget.onChanged();
  }

  void _removeVariant(ImportReviewItem item, String variantId) {
    setState(() {
      item.variants.removeWhere((v) => v.id == variantId);
      if (item.variants.isEmpty) {
        item.price ??= null;
      }
    });
    widget.onChanged();
  }
}

class _ReadySummaryCard extends StatelessWidget {
  const _ReadySummaryCard({required this.summary, required this.s});

  final ImportReviewSummary summary;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.fact_check_outlined,
            color: AppColors.accentPurple,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _importReadySummaryText(s, summary),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IssuesSummaryCard extends StatelessWidget {
  const _IssuesSummaryCard({
    required this.summary,
    required this.s,
    required this.onIssueTap,
  });

  final ImportReviewSummary summary;
  final AppStrings s;
  final void Function(ImportIssue) onIssueTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: Color(0xFFB45309),
              ),
              const SizedBox(width: 6),
              Text(
                s.t('importReviewIssues'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: Color(0xFFB45309),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _IssueChip(
                label: '${s.t('importIssuesTotal')}: ${summary.totalIssues}',
                onTap: summary.issues.isNotEmpty
                    ? () => onIssueTap(summary.issues.first)
                    : null,
              ),
              if (summary.duplicates > 0)
                _IssueChip(
                  label:
                      '${s.t('importDuplicates')}: ${summary.duplicates}',
                  onTap: () => onIssueTap(
                    summary.issues.firstWhere(
                      (i) =>
                          i.type == ImportIssueType.duplicateDraft ||
                          i.type == ImportIssueType.duplicateExisting ||
                          i.type == ImportIssueType.priceConflict,
                      orElse: () => summary.issues.first,
                    ),
                  ),
                ),
              if (summary.missingPrices > 0)
                _IssueChip(
                  label:
                      '${s.t('importMissingPrice')}: ${summary.missingPrices}',
                  onTap: () => onIssueTap(
                    summary.issues.firstWhere(
                      (i) =>
                          i.type == ImportIssueType.missingPrice ||
                          i.type == ImportIssueType.zeroPrice,
                      orElse: () => summary.issues.first,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StickySaveBar extends StatelessWidget {
  const _StickySaveBar({
    required this.summary,
    required this.saving,
    required this.canSave,
    required this.disableReasonKey,
    required this.onSave,
    required this.s,
  });

  final ImportReviewSummary summary;
  final bool saving;
  final bool canSave;
  final String? disableReasonKey;
  final VoidCallback onSave;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final disabled = saving || !canSave;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _importReadySummaryText(s, summary),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textSubtle),
            ),
            const SizedBox(height: 8),
            AppPrimaryButton(
              label: s.t('importSave'),
              loading: saving,
              onPressed: disabled ? null : onSave,
            ),
            if (!canSave && disableReasonKey != null) ...[
              const SizedBox(height: 6),
              Text(
                s.t(disableReasonKey!),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.error,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DuplicateActions extends StatelessWidget {
  const _DuplicateActions({
    required this.s,
    required this.meta,
    required this.onChanged,
  });

  final AppStrings s;
  final ImportDuplicateMeta meta;
  final ValueChanged<ImportDuplicateResolution> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: [
        Text(
          s.t('importDuplicateAction'),
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        _ActionChip(
          label: s.t('importDupKeep'),
          selected: meta.resolution == ImportDuplicateResolution.keep,
          onTap: () => onChanged(ImportDuplicateResolution.keep),
        ),
        _ActionChip(
          label: s.t('importDupEdit'),
          selected: meta.resolution == ImportDuplicateResolution.edit,
          onTap: () => onChanged(ImportDuplicateResolution.edit),
        ),
        _ActionChip(
          label: s.t('importDupRemove'),
          selected: meta.resolution == ImportDuplicateResolution.skip,
          onTap: () => onChanged(ImportDuplicateResolution.skip),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _ImportPriceField extends StatefulWidget {
  const _ImportPriceField({
    required this.label,
    required this.price,
    required this.currency,
    required this.invalidMessage,
    required this.onPriceChanged,
    this.highlightMissing = false,
  });

  final String label;
  final double? price;
  final String currency;
  final String invalidMessage;
  final ValueChanged<double?> onPriceChanged;
  final bool highlightMissing;

  @override
  State<_ImportPriceField> createState() => _ImportPriceFieldState();
}

class _ImportPriceFieldState extends State<_ImportPriceField> {
  late final TextEditingController _controller;
  final _focusNode = FocusNode();
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: DecimalPriceInputFormatter.displayValue(widget.price),
    );
    _focusNode.addListener(_handleFocus);
  }

  @override
  void didUpdateWidget(covariant _ImportPriceField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final display = DecimalPriceInputFormatter.displayValue(widget.price);
    if (oldWidget.price != widget.price &&
        !_focusNode.hasFocus &&
        _controller.text != display) {
      _controller.text = display;
    }
  }

  void _handleFocus() {
    if (!_focusNode.hasFocus) {
      setState(() => _touched = true);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  String? get _errorText {
    if (!_touched) return null;
    if (DecimalPriceInputFormatter.isInvalidComplete(_controller.text)) {
      return widget.invalidMessage;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final showMissing = widget.highlightMissing &&
        widget.price == null &&
        _controller.text.trim().isEmpty &&
        _errorText == null;

    return AppTextFormField(
      label: widget.label,
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.end,
      autocorrect: false,
      enableSuggestions: false,
      suffixText: widget.currency,
      errorText: _errorText,
      showWarningBorder: showMissing,
      inputFormatters: const [DecimalPriceInputFormatter()],
      onChanged: (value) {
        widget.onPriceChanged(DecimalPriceInputFormatter.parse(value));
        if (_touched) setState(() {});
      },
      hint: '0',
    );
  }
}

class _CompactField extends StatefulWidget {
  const _CompactField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.englishOnly = false,
    this.englishInvalidMessage,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool englishOnly;
  final String? englishInvalidMessage;

  @override
  State<_CompactField> createState() => _CompactFieldState();
}

class _CompactFieldState extends State<_CompactField> {
  late final TextEditingController _controller;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    if (widget.englishOnly && !isValidEnglishFieldContent(widget.value)) {
      _touched = true;
    }
  }

  @override
  void didUpdateWidget(covariant _CompactField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? get _errorText {
    if (!widget.englishOnly || !_touched) return null;
    return validateEnglishField(
      _controller.text,
      invalidMessage: widget.englishInvalidMessage ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppTextFormField(
      label: widget.label,
      controller: _controller,
      englishOnly: widget.englishOnly,
      englishInvalidMessage: widget.englishInvalidMessage,
      errorText: _errorText,
      onChanged: (value) {
        if (!_touched) setState(() => _touched = true);
        widget.onChanged(value);
        if (widget.englishOnly) setState(() {});
      },
    );
  }
}

class _PriceText extends StatelessWidget {
  const _PriceText({
    required this.amount,
    required this.currency,
  });

  final String amount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final text = amount.isEmpty ? currency : '$amount $currency';
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: AppColors.textSubtle,
      ),
    );
  }
}

class _ItemImageButton extends StatelessWidget {
  const _ItemImageButton({
    required this.imageUrl,
    required this.onSearch,
  });

  final String? imageUrl;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onSearch,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.border,
              style: imageUrl == null || imageUrl!.isEmpty
                  ? BorderStyle.solid
                  : BorderStyle.none,
            ),
          ),
          child: imageUrl != null && imageUrl!.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: EnsNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    width: 52,
                    height: 52,
                    placeholder: const Icon(
                      Icons.image_outlined,
                      size: 20,
                      color: AppColors.textSubtle,
                    ),
                  ),
                )
              : const Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 20,
                  color: AppColors.accentPurple,
                ),
        ),
      ),
    );
  }
}

class _CompactTextArea extends StatefulWidget {
  const _CompactTextArea({
    required this.label,
    required this.value,
    required this.onChanged,
    this.englishOnly = false,
    this.englishInvalidMessage,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool englishOnly;
  final String? englishInvalidMessage;

  @override
  State<_CompactTextArea> createState() => _CompactTextAreaState();
}

class _CompactTextAreaState extends State<_CompactTextArea> {
  late final TextEditingController _controller;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    if (widget.englishOnly && !isValidEnglishFieldContent(widget.value)) {
      _touched = true;
    }
  }

  @override
  void didUpdateWidget(covariant _CompactTextArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? get _errorText {
    if (!widget.englishOnly || !_touched) return null;
    return validateEnglishField(
      _controller.text,
      invalidMessage: widget.englishInvalidMessage ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppTextFormField(
      label: widget.label,
      controller: _controller,
      maxLines: 2,
      englishOnly: widget.englishOnly,
      englishInvalidMessage: widget.englishInvalidMessage,
      errorText: _errorText,
      onChanged: (value) {
        if (!_touched) setState(() => _touched = true);
        widget.onChanged(value);
        if (widget.englishOnly) setState(() {});
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _IssueChip extends StatelessWidget {
  const _IssueChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
}
