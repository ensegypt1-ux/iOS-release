import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers/recently_updated_catalog_provider.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/price_format.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../menus/menu_health/menu_owner_refresh.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/menu_item.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/catalog_list_cards.dart';
import '../../../shared/widgets/dashboard/catalog_page_ui.dart';
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart' show AppBarAddAction;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../utils/menu_item_options.dart';

class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {
  List<MenuItemModel> _items = [];
  List<CategoryModel> _categories = [];
  bool _loading = true;
  int _page = 1;
  int _totalPages = 1;
  String _currency = 'SAR';
  final _searchInput = TextEditingController();
  String _appliedSearch = '';
  int? _categoryFilter;
  int? _appliedCategoryFilter;
  String? _availabilityFilter;
  String? _appliedAvailabilityFilter;
  String? _healthFilter;
  bool _routeQueryApplied = false;
  int _loadGeneration = 0;
  final _listScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeQueryApplied) return;
    _routeQueryApplied = true;
    final qp = GoRouterState.of(context).uri.queryParameters;
    _healthFilter = qp['healthFilter'];
    final availability = qp['availability'];
    if (availability == 'false') {
      _availabilityFilter = 'false';
      _appliedAvailabilityFilter = 'false';
    }
    _load(page: 1);
  }

  @override
  void dispose() {
    _searchInput.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  Future<void> _load({required int page}) async {
    final generation = ++_loadGeneration;
    setState(() => _loading = true);
    final locale = ref.read(localeProvider);
    final search = _appliedSearch.trim();
    try {
      final detail =
          await ref.read(menusRepositoryProvider).fetchMenuDetail(widget.menuId);
      if (!mounted || generation != _loadGeneration) return;
      final cats = await ref.read(categoriesRepositoryProvider).fetchCategories(
            menuId: widget.menuId,
            page: 1,
            limit: 500,
            locale: locale,
          );
      if (!mounted || generation != _loadGeneration) return;
      bool? available;
      if (_appliedAvailabilityFilter == 'true') {
        available = true;
      } else if (_appliedAvailabilityFilter == 'false') {
        available = false;
      }
      final result = await ref.read(itemsRepositoryProvider).fetchItems(
            menuId: widget.menuId,
            page: _healthFilter != null ? 1 : page,
            limit: _healthFilter != null ? 500 : 20,
            search: search.isEmpty ? null : search,
            categoryId: _appliedCategoryFilter,
            available: available,
            locale: locale,
          );
      if (!mounted || generation != _loadGeneration) return;
      var items = result.items;
      if (_healthFilter == 'noImage') {
        items = items
            .where((i) => i.image == null || i.image!.trim().isEmpty)
            .toList();
      } else if (_healthFilter == 'noDescription') {
        items = items
            .where(
              (i) =>
                  (i.descriptionAr == null || i.descriptionAr!.trim().isEmpty) &&
                  (i.descriptionEn == null || i.descriptionEn!.trim().isEmpty),
            )
            .toList();
      }
      final highlightItemId = ref
          .read(recentlyUpdatedItemIdProvider.notifier)
          .forMenu(widget.menuId);
      setState(() {
        _currency = detail.menu.currency;
        _categories = cats.categories;
        _items = highlightItemId != null
            ? _pinItemToTop(items, highlightItemId)
            : items;
        _page = _healthFilter != null ? 1 : page;
        _totalPages = _healthFilter != null ? 1 : result.pagination.totalPages;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  void _applyFilters({String? searchQuery}) {
    final trimmed = (searchQuery ?? _searchInput.text).trim();
    setState(() {
      _appliedSearch = trimmed;
      _appliedCategoryFilter = _categoryFilter;
      _appliedAvailabilityFilter = _availabilityFilter;
    });
    _load(page: 1);
  }

  void _handleSearch(String query) => _applyFilters(searchQuery: query);

  void _handleReset() {
    _searchInput.clear();
    setState(() {
      _appliedSearch = '';
      _categoryFilter = null;
      _appliedCategoryFilter = null;
      _availabilityFilter = null;
      _appliedAvailabilityFilter = null;
    });
    _load(page: 1);
  }

  String? _categoryName(MenuItemModel item) {
    if (item.categoryId == null) return null;
    final match = _categories.where((c) => c.id == item.categoryId);
    if (match.isEmpty) return null;
    return match.first.localizedName(ref.read(localeProvider));
  }

  List<MenuItemModel> _pinItemToTop(List<MenuItemModel> items, int itemId) {
    final index = items.indexWhere((item) => item.id == itemId);
    if (index < 0) return items;
    if (index == 0) return items;
    final pinned = items[index];
    return [
      pinned,
      ...items.sublist(0, index),
      ...items.sublist(index + 1),
    ];
  }

  Future<void> _ensureSavedItemVisible(int savedItemId) async {
    if (_items.any((item) => item.id == savedItemId)) {
      if (_items.first.id != savedItemId) {
        setState(() => _items = _pinItemToTop(_items, savedItemId));
      }
      return;
    }

    try {
      final locale = ref.read(localeProvider);
      final item = await ref.read(itemsRepositoryProvider).fetchItem(
            menuId: widget.menuId,
            itemId: savedItemId,
            locale: locale,
          );
      if (!mounted ||
          ref.read(recentlyUpdatedItemIdProvider.notifier).forMenu(
                widget.menuId,
              ) !=
              savedItemId) {
        return;
      }
      setState(() => _items = [item, ..._items]);
    } catch (_) {
      // Item saved; list refresh still shows server order.
    }
  }

  Future<void> _scrollListToTop() async {
    if (!_listScrollController.hasClients) return;
    await _listScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _reloadAfterItemSave(int? savedItemId) async {
    if (savedItemId == null) {
      await _load(page: _page);
      return;
    }

    ref.read(recentlyUpdatedItemIdProvider.notifier).set(
          widget.menuId,
          savedItemId,
        );
    await _load(page: 1);
    await _ensureSavedItemVisible(savedItemId);
    await _scrollListToTop();
  }

  Future<void> _openCreate() async {
    final savedItemId =
        await context.push<int?>('/menus/${widget.menuId}/items/new');
    await _reloadAfterItemSave(savedItemId);
  }

  Future<void> _deleteItem(MenuItemModel item) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('deleteItem')),
        content: Text(s.t('confirmDelete')),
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
    if (confirmed != true) return;
    try {
      await ref
          .read(itemsRepositoryProvider)
          .deleteItem(
            widget.menuId,
            item.id,
            entityName: item.localizedName(locale),
          );
      refreshMenuOwnerData(ref, widget.menuId);
      if (item.id ==
          ref.read(recentlyUpdatedItemIdProvider.notifier).forMenu(
                widget.menuId,
              )) {
        ref.read(recentlyUpdatedItemIdProvider.notifier).set(
              widget.menuId,
              null,
            );
      }
      await _load(page: _page);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final isSearching = _appliedSearch.trim().isNotEmpty ||
        _appliedCategoryFilter != null ||
        _appliedAvailabilityFilter != null;
    final highlightItemId = ref.watch(
      recentlyUpdatedItemIdProvider.select((map) => map[widget.menuId]),
    );

    final categoryNames = {
      for (final cat in _categories) cat.id: cat.localizedName(locale),
    };

    ref.listen<int?>(
      recentlyUpdatedItemIdProvider.select((map) => map[widget.menuId]),
      (prev, next) {
      if (next == null || _items.isEmpty || prev == next) return;
      setState(() => _items = _pinItemToTop(_items, next));
    },
    );

    ref.listen<Map<int, int>>(menuCatalogRefreshProvider, (prev, next) {
      final prevV = prev?[widget.menuId] ?? 0;
      final nextV = next[widget.menuId] ?? 0;
      if (nextV > prevV) {
        _load(page: _page);
      }
    });

    ref.listen<String>(localeProvider, (prev, next) {
      if (prev != null && prev != next) {
        _load(page: 1);
      }
    });

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('itemsTitle'),
      onRefresh: () => _load(page: _page),
      additionalAppBarActions: [
        AppBarAddAction(
          label: s.t('mobileFabAddItem'),
          onPressed: _openCreate,
        ),
      ],
      body: ListView(
        controller: _listScrollController,
        padding: catalogContentPadding(context, hasFab: false),
        children: [
          ItemsCatalogFilterBar(
            searchHint: s.t('searchByName'),
            resetLabel: s.t('reset'),
            categoryLabel: s.t('category'),
            allCategoriesLabel: s.t('allCategories'),
            allStatusLabel: s.t('allStatus'),
            availableLabel: s.t('available'),
            unavailableLabel: s.t('unavailable'),
            filtersLabel: s.t('availability'),
            searchController: _searchInput,
            categoryId: _categoryFilter,
            categories: _categories.map((c) => c.id).toList(),
            categoryNames: categoryNames,
            availability: _availabilityFilter,
            onSearch: _handleSearch,
            onReset: _handleReset,
            onCategoryChanged: (value) {
              setState(() => _categoryFilter = value);
              _applyFilters();
            },
            onAvailabilityChanged: (value) {
              setState(() => _availabilityFilter = value);
              _applyFilters();
            },
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loading)
            const CatalogListSkeleton(itemCount: 6)
          else if (_items.isEmpty)
            MenuEmptyState(
              icon: Icons.fastfood_outlined,
              title: isSearching ? s.t('noSearchResultsItems') : s.t('noItems'),
              subtitle: isSearching ? null : s.t('noItemsDescription'),
              actionLabel: null,
              onAction: null,
            )
          else
            responsiveCatalogList(
              context: context,
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                final original = item.originalPrice;
                final optionsLabel = itemOptionsSummary(
                  sizes: item.sizes,
                  variants: item.variants,
                  sizesCountLabel: s.t('itemSizesCount'),
                  addOnsCountLabel: s.t('itemAddOnsCount'),
                );
                final isHighlighted = highlightItemId == item.id;
                return ItemListCard(
                  name: item.localizedName(locale),
                  categoryName: _categoryName(item),
                  imageUrl: item.image ?? '',
                  isAvailable: item.isAvailable,
                  priceLabel: formatMenuPrice(item.price, _currency, locale),
                  originalPriceLabel: original != null
                      ? formatMenuPrice(original, _currency, locale)
                      : null,
                  discountPercent: item.discountPercent,
                  optionsLabel: optionsLabel,
                  statusLabel:
                      item.isAvailable ? s.t('available') : s.t('unavailable'),
                  highlighted: isHighlighted,
                  updatedBadgeLabel:
                      isHighlighted ? s.t('recentlyUpdated') : null,
                  onEdit: () async {
                    final savedItemId = await context.push<int?>(
                      '/menus/${widget.menuId}/items/${item.id}/edit',
                    );
                    await _reloadAfterItemSave(savedItemId);
                  },
                  onDelete: () => _deleteItem(item),
                );
              },
            ),
          CatalogPaginationBar(
            page: _page,
            totalPages: _totalPages,
            onPageChanged: (page) => _load(page: page),
            previousLabel: s.t('paginationPrevious'),
            nextLabel: s.t('paginationNext'),
          ),
        ],
      ),
    );
  }
}
