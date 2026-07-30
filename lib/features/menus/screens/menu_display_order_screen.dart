import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/menu_item.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../utils/display_order_utils.dart';

/// Reorder categories (PUT sortOrder) and items within a category
/// (POST items/reorder) — explicit Save Order flow matching web contracts.
class MenuDisplayOrderScreen extends ConsumerStatefulWidget {
  const MenuDisplayOrderScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuDisplayOrderScreen> createState() =>
      _MenuDisplayOrderScreenState();
}

class _MenuDisplayOrderScreenState
    extends ConsumerState<MenuDisplayOrderScreen> {
  static const int _pageLimit = 100;

  bool _showItemsTab = false;

  List<CategoryModel> _categories = [];
  List<int> _savedCategoryIds = [];

  List<MenuItemModel> _items = [];
  List<int> _savedItemIds = [];

  int? _selectedCategoryId;
  bool _loadingCategories = true;
  bool _loadingItems = false;
  bool _itemsFullyLoaded = false;
  String? _itemsLoadError;
  bool _saving = false;
  String? _error;

  int _itemsLoadToken = 0;

  bool get _categoriesDirty => !displayOrderIdsEqual(
    _categories.map((c) => c.id).toList(),
    _savedCategoryIds,
  );

  bool get _itemsDirty =>
      !displayOrderIdsEqual(_items.map((i) => i.id).toList(), _savedItemIds);

  bool get _isDirty => _showItemsTab ? _itemsDirty : _categoriesDirty;

  bool get _canSaveCategories =>
      !_saving &&
      !_loadingCategories &&
      _categoriesDirty &&
      _categories.isNotEmpty;

  bool get _canSaveItems =>
      !_saving &&
      !_loadingItems &&
      _itemsFullyLoaded &&
      _itemsLoadError == null &&
      _itemsDirty &&
      _items.isNotEmpty &&
      _selectedCategoryId != null;

  bool get _canDragCategories =>
      !_saving && !_loadingCategories && _categories.isNotEmpty;

  bool get _canDragItems =>
      !_saving &&
      !_loadingItems &&
      _itemsFullyLoaded &&
      _itemsLoadError == null &&
      _items.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<bool> _confirmDiscardIfNeeded({bool restoreOnDiscard = true}) async {
    if (_saving) return false;
    if (!_isDirty) return true;
    final s = AppStrings(ref.read(localeProvider));
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('displayOrderDiscardTitle')),
        content: Text(s.t('displayOrderDiscardMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('displayOrderStay')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.t('displayOrderDiscard')),
          ),
        ],
      ),
    );
    if (discard != true) return false;
    if (restoreOnDiscard) {
      setState(_restoreDirtySnapshot);
    }
    return true;
  }

  void _restoreDirtySnapshot() {
    if (_showItemsTab) {
      final byId = {for (final item in _items) item.id: item};
      _items = [
        for (final id in _savedItemIds)
          if (byId[id] != null) byId[id]!,
      ];
    } else {
      final byId = {for (final category in _categories) category.id: category};
      _categories = [
        for (final id in _savedCategoryIds)
          if (byId[id] != null) byId[id]!,
      ];
    }
  }

  Future<void> _loadCategories({bool preserveSelection = true}) async {
    setState(() {
      _loadingCategories = true;
      _error = null;
    });
    try {
      final locale = ref.read(localeProvider);
      final categories = await ref
          .read(categoriesRepositoryProvider)
          .fetchAllCategories(
            menuId: widget.menuId,
            locale: locale,
            pageLimit: _pageLimit,
          );
      categories.sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });
      if (!mounted) return;
      final previousSelection = preserveSelection ? _selectedCategoryId : null;
      final selected =
          previousSelection != null &&
              categories.any((c) => c.id == previousSelection)
          ? previousSelection
          : (categories.isNotEmpty ? categories.first.id : null);
      setState(() {
        _categories = categories;
        _savedCategoryIds = categories.map((c) => c.id).toList();
        _loadingCategories = false;
        _selectedCategoryId = selected;
      });
      if (selected != null) {
        await _loadItems(selected, force: true);
      } else {
        setState(() {
          _items = [];
          _savedItemIds = [];
          _itemsFullyLoaded = true;
          _itemsLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingCategories = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _loadItems(int categoryId, {bool force = false}) async {
    if (!force && categoryId == _selectedCategoryId && _itemsFullyLoaded) {
      return;
    }
    final token = ++_itemsLoadToken;
    setState(() {
      _loadingItems = true;
      _selectedCategoryId = categoryId;
      _itemsFullyLoaded = false;
      _itemsLoadError = null;
      _items = [];
      _savedItemIds = [];
    });
    try {
      final locale = ref.read(localeProvider);
      final items = await ref
          .read(itemsRepositoryProvider)
          .fetchAllItems(
            menuId: widget.menuId,
            categoryId: categoryId,
            locale: locale,
            pageLimit: _pageLimit,
          );
      if (!mounted || token != _itemsLoadToken) return;
      setState(() {
        _items = items;
        _savedItemIds = items.map((i) => i.id).toList();
        _loadingItems = false;
        _itemsFullyLoaded = true;
        _itemsLoadError = null;
      });
    } catch (e) {
      if (!mounted || token != _itemsLoadToken) return;
      setState(() {
        _loadingItems = false;
        _itemsFullyLoaded = false;
        _itemsLoadError = e.toString();
        _items = [];
        _savedItemIds = [];
      });
    }
  }

  Future<void> _onRefresh() async {
    if (_saving) return;
    if (!await _confirmDiscardIfNeeded(restoreOnDiscard: false)) return;
    await _loadCategories();
  }

  Future<void> _switchTab(bool showItems) async {
    if (showItems == _showItemsTab) return;
    if (_saving) return;
    if (!await _confirmDiscardIfNeeded()) return;
    if (!mounted) return;
    setState(() => _showItemsTab = showItems);
    if (showItems && _selectedCategoryId != null && !_itemsFullyLoaded) {
      await _loadItems(_selectedCategoryId!, force: true);
    }
  }

  Future<void> _onCategoryChanged(int? categoryId) async {
    if (categoryId == null || categoryId == _selectedCategoryId) return;
    if (_saving) return;
    if (_itemsDirty && !await _confirmDiscardIfNeeded()) return;
    if (!mounted) return;
    await _loadItems(categoryId, force: true);
  }

  void _onReorderCategories(int oldIndex, int newIndex) {
    if (!_canDragCategories) return;
    setState(() {
      _categories = displayOrderApplyMoveAdjusted(
        _categories,
        oldIndex,
        newIndex,
      );
    });
  }

  void _onReorderItems(int oldIndex, int newIndex) {
    if (!_canDragItems) return;
    setState(() {
      _items = displayOrderApplyMoveAdjusted(_items, oldIndex, newIndex);
    });
  }

  Future<void> _saveCategoryOrder() async {
    if (!_canSaveCategories || _saving) return;
    final s = AppStrings(ref.read(localeProvider));
    final locale = ref.read(localeProvider);
    setState(() => _saving = true);
    try {
      final repo = ref.read(categoriesRepositoryProvider);
      final changedIndexes = <int>[
        for (var i = 0; i < _categories.length; i++)
          if (_categories[i].sortOrder != i) i,
      ];
      if (changedIndexes.isEmpty) {
        // Preserve current order — no requests, no activity.
        return;
      }
      for (final i in changedIndexes) {
        final category = _categories[i];
        final name = category.localizedName(locale).trim().isNotEmpty
            ? category.localizedName(locale).trim()
            : (category.nameAr.trim().isNotEmpty
                ? category.nameAr.trim()
                : category.nameEn.trim());
        await repo.updateCategory(
          widget.menuId,
          category.id,
          {'sortOrder': i},
          entityName: name.isNotEmpty ? name : null,
        );
      }
      if (!mounted) return;
      await _loadCategories();
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('displayOrderSaved'));
    } catch (e) {
      if (!mounted) return;
      EnsmenuNotification.error(
        context,
        e.toString().isNotEmpty ? e.toString() : s.t('displayOrderSaveFailed'),
      );
      await _loadCategories();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveItemOrder() async {
    if (!_canSaveItems || _saving) return;
    final s = AppStrings(ref.read(localeProvider));
    final categoryId = _selectedCategoryId!;
    setState(() => _saving = true);
    try {
      final changed = [
        for (var i = 0; i < _items.length; i++)
          if (_items[i].sortOrder != i) (id: _items[i].id, sortOrder: i),
      ];
      if (changed.isEmpty) {
        return;
      }
      await ref
          .read(menusRepositoryProvider)
          .reorderItems(widget.menuId, changed);
      if (!mounted) return;
      await _loadItems(categoryId, force: true);
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('displayOrderSaved'));
    } catch (e) {
      if (!mounted) return;
      EnsmenuNotification.error(
        context,
        e.toString().isNotEmpty ? e.toString() : s.t('displayOrderSaveFailed'),
      );
      await _loadItems(categoryId, force: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  CategoryModel? get _selectedCategory {
    final id = _selectedCategoryId;
    if (id == null) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final canSave = _showItemsTab ? _canSaveItems : _canSaveCategories;

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('displayOrderTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: _onRefresh,
      onConfirmLeave: _confirmDiscardIfNeeded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: shellTabContentPadding(context).copyWith(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DisplayOrderHint(text: s.t('displayOrderHint')),
                const SizedBox(height: 10),
                _SegmentedTabs(
                  showItemsTab: _showItemsTab,
                  categoriesLabel: s.t('displayOrderCategoriesTab'),
                  itemsLabel: s.t('displayOrderItemsTab'),
                  enabled: !_saving,
                  onChanged: _switchTab,
                ),
              ],
            ),
          ),
          Expanded(
            child: _showItemsTab
                ? _buildItemsBody(context, s, locale)
                : _buildCategoriesBody(context, s, locale),
          ),
          _SaveBar(
            dirty: _isDirty,
            canSave: canSave,
            saving: _saving,
            unsavedLabel: s.t('displayOrderUnsaved'),
            saveLabel: s.t('displayOrderSave'),
            savingLabel: s.t('displayOrderSaving'),
            onSave: _showItemsTab ? _saveItemOrder : _saveCategoryOrder,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesBody(
    BuildContext context,
    AppStrings s,
    String locale,
  ) {
    if (_loadingCategories) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadCategories,
                child: Text(s.t('retry')),
              ),
            ],
          ),
        ),
      );
    }
    if (_categories.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.reorder_rounded,
            title: s.t('displayOrderCategoriesEmpty'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: shellTabContentPadding(context).copyWith(top: 0, bottom: 8),
          child: _SectionHeader(
            title: s.t('displayOrderCategoriesSection'),
            countLabel: s
                .t('displayOrderCategoryCount')
                .replaceAll('{count}', '${_categories.length}'),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: shellTabContentPadding(context).copyWith(top: 0),
            buildDefaultDragHandles: false,
            itemCount: _categories.length,
            onReorderItem: (oldIndex, newIndex) {
              if (!_canDragCategories) return;
              _onReorderCategories(oldIndex, newIndex);
            },
            itemBuilder: (context, index) {
              final category = _categories[index];
              return _DragRow(
                key: ValueKey('cat-${category.id}'),
                index: index,
                label: category.localizedName(locale),
                subtitle: category.isActive ? null : s.t('inactiveLabel'),
                dragEnabled: _canDragCategories,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemsBody(BuildContext context, AppStrings s, String locale) {
    if (_categories.isEmpty && !_loadingCategories) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.reorder_rounded,
            title: s.t('displayOrderCategoriesEmpty'),
          ),
        ],
      );
    }

    final selected = _selectedCategory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: shellTabContentPadding(context).copyWith(top: 0, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(
                title: s.t('displayOrderItemsSection'),
                countLabel: selected == null
                    ? null
                    : s
                          .t('displayOrderItemCount')
                          .replaceAll('{count}', '${_items.length}'),
              ),
              if (selected != null) ...[
                const SizedBox(height: 4),
                Text(
                  selected.localizedName(locale),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentPurple,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                key: ValueKey('display-order-cat-$_selectedCategoryId'),
                initialValue: _selectedCategoryId,
                decoration: InputDecoration(
                  labelText: s.t('displayOrderSelectCategory'),
                  isDense: true,
                ),
                items: _categories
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
                onChanged: _saving ? null : _onCategoryChanged,
              ),
            ],
          ),
        ),
        Expanded(child: _buildItemsList(context, s, locale)),
      ],
    );
  }

  Widget _buildItemsList(BuildContext context, AppStrings s, String locale) {
    if (_loadingItems) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(strokeWidth: 2),
            const SizedBox(height: 12),
            Text(
              s.t('displayOrderLoadingItems'),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    if (_itemsLoadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_itemsLoadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _selectedCategoryId == null
                    ? null
                    : () => _loadItems(_selectedCategoryId!, force: true),
                child: Text(s.t('retry')),
              ),
            ],
          ),
        ),
      );
    }
    if (!_itemsFullyLoaded) {
      return Center(
        child: Text(
          s.t('displayOrderItemsIncomplete'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.reorder_rounded,
            title: s.t('displayOrderItemsEmpty'),
          ),
        ],
      );
    }
    return ReorderableListView.builder(
      padding: shellTabContentPadding(context).copyWith(top: 0),
      buildDefaultDragHandles: false,
      itemCount: _items.length,
      onReorderItem: (oldIndex, newIndex) {
        if (!_canDragItems) return;
        _onReorderItems(oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final item = _items[index];
        return _DragRow(
          key: ValueKey('item-${item.id}'),
          index: index,
          label: item.localizedName(locale),
          subtitle: item.isAvailable ? null : s.t('unavailableLabel'),
          dragEnabled: _canDragItems,
        );
      },
    );
  }
}

class _DisplayOrderHint extends StatelessWidget {
  const _DisplayOrderHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.softPurple,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.accentPurple.withValues(alpha: 0.9),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.countLabel});

  final String title;
  final String? countLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (countLabel != null)
          Text(
            countLabel!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.dirty,
    required this.canSave,
    required this.saving,
    required this.unsavedLabel,
    required this.saveLabel,
    required this.savingLabel,
    required this.onSave,
  });

  final bool dirty;
  final bool canSave;
  final bool saving;
  final String unsavedLabel;
  final String saveLabel;
  final String savingLabel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dirty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    unsavedLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              FilledButton(
                onPressed: canSave ? onSave : null,
                child: saving
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(savingLabel),
                        ],
                      )
                    : Text(saveLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.showItemsTab,
    required this.categoriesLabel,
    required this.itemsLabel,
    required this.onChanged,
    this.enabled = true,
  });

  final bool showItemsTab;
  final String categoriesLabel;
  final String itemsLabel;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.softPurple,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: _SegmentButton(
                label: categoriesLabel,
                selected: !showItemsTab,
                onTap: enabled ? () => onChanged(false) : null,
              ),
            ),
            Expanded(
              child: _SegmentButton(
                label: itemsLabel,
                selected: showItemsTab,
                onTap: enabled ? () => onChanged(true) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.background : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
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

class _DragRow extends StatelessWidget {
  const _DragRow({
    required super.key,
    required this.index,
    required this.label,
    required this.dragEnabled,
    this.subtitle,
  });

  final int index;
  final String label;
  final String? subtitle;
  final bool dragEnabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.softPurple,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accentPurple,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSubtle,
                    ),
                  ),
              ],
            ),
          ),
          if (dragEnabled)
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.drag_handle_rounded,
                  color: AppColors.textSubtle,
                ),
              ),
            )
          else
            Icon(
              Icons.drag_handle_rounded,
              color: AppColors.textSubtle.withValues(alpha: 0.35),
            ),
        ],
      ),
    );
  }
}
