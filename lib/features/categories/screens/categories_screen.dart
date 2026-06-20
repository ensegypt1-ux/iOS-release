import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/providers/recently_updated_catalog_provider.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../menus/menu_health/menu_owner_refresh.dart';
import '../../../shared/models/category.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/catalog_list_cards.dart';
import '../../../shared/widgets/dashboard/catalog_page_ui.dart';
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart' show AppBarAddAction;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  static const _pageSize = 20;

  /// Full menu category list â€” all API pages merged; search runs on this set.
  List<CategoryModel> _allCategories = [];
  bool _loading = true;
  int _page = 1;
  final _searchInput = TextEditingController();
  String _appliedSearch = '';
  int _loadGeneration = 0;
  final _listScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchInput.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  List<CategoryModel> _filteredCategories(String locale) {
    final query = _appliedSearch.trim().toLowerCase();
    if (query.isEmpty) return _allCategories;
    return _allCategories.where((cat) {
      final name = cat.localizedName(locale).trim().toLowerCase();
      return name.contains(query);
    }).toList();
  }

  int _totalPagesFor(String locale) {
    final count = _orderedCategories(locale).length;
    if (count == 0) return 1;
    return (count / _pageSize).ceil();
  }

  List<CategoryModel> _pinCategoryToTop(
    List<CategoryModel> categories,
    int categoryId,
  ) {
    final index = categories.indexWhere((cat) => cat.id == categoryId);
    if (index < 0 || index == 0) return categories;
    final pinned = categories[index];
    return [
      pinned,
      ...categories.sublist(0, index),
      ...categories.sublist(index + 1),
    ];
  }

  List<CategoryModel> _orderedCategories(String locale) {
    final filtered = _filteredCategories(locale);
    final highlightId = ref
        .read(recentlyUpdatedCategoryIdProvider.notifier)
        .forMenu(widget.menuId);
    if (highlightId == null) return filtered;
    return _pinCategoryToTop(filtered, highlightId);
  }

  List<CategoryModel> _visibleCategories(String locale) {
    final ordered = _orderedCategories(locale);
    if (ordered.isEmpty) return const [];
    final totalPages = _totalPagesFor(locale);
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _pageSize;
    final end = (start + _pageSize).clamp(0, ordered.length);
    return ordered.sublist(start, end);
  }

  Future<void> _scrollListToTop() async {
    if (!_listScrollController.hasClients) return;
    await _listScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _reloadAfterCategorySave(int? savedCategoryId) async {
    if (savedCategoryId == null) {
      await _load(page: _page);
      return;
    }

    ref.read(recentlyUpdatedCategoryIdProvider.notifier).set(
          widget.menuId,
          savedCategoryId,
        );
    await _load(page: 1);
    await _scrollListToTop();
  }

  Future<void> _openCreate() async {
    final savedCategoryId = await context.push<int?>(
      '/menus/${widget.menuId}/categories/new',
    );
    await _reloadAfterCategorySave(savedCategoryId);
  }

  Future<void> _load({int? page}) async {
    final generation = ++_loadGeneration;
    setState(() => _loading = true);
    final locale = ref.read(localeProvider);
    try {
      final all = await ref.read(categoriesRepositoryProvider).fetchAllCategories(
            menuId: widget.menuId,
            locale: locale,
          );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _allCategories = all;
        _loading = false;
        if (page != null) {
          _page = page;
        }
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

  void _handleSearch(String query) {
    setState(() {
      _appliedSearch = query.trim();
      _page = 1;
    });
  }

  void _handleReset() {
    _searchInput.clear();
    setState(() {
      _appliedSearch = '';
      _page = 1;
    });
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final name = category.localizedName(locale);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('deleteCategory')),
        content: Text('${s.t('confirmDelete')} Â«$nameÂ»'),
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
          .read(categoriesRepositoryProvider)
          .deleteCategory(
            widget.menuId,
            category.id,
            entityName: category.localizedName(locale),
          );
      refreshMenuOwnerData(ref, widget.menuId);
      if (category.id ==
          ref.read(recentlyUpdatedCategoryIdProvider.notifier).forMenu(
                widget.menuId,
              )) {
        ref.read(recentlyUpdatedCategoryIdProvider.notifier).set(
              widget.menuId,
              null,
            );
      }
      final totalPages = _totalPagesFor(locale);
      final nextPage = _page > totalPages ? totalPages : _page;
      await _load(page: nextPage.clamp(1, totalPages));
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
    final isSearching = _appliedSearch.trim().isNotEmpty;
    final highlightCategoryId = ref.watch(
      recentlyUpdatedCategoryIdProvider.select((map) => map[widget.menuId]),
    );
    final visibleCategories = _visibleCategories(locale);
    final totalPages = _totalPagesFor(locale);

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
      title: s.t('categoriesTitle'),
      onRefresh: () => _load(page: _page),
      additionalAppBarActions: [
        AppBarAddAction(
          label: s.t('mobileFabAddCategory'),
          onPressed: _openCreate,
        ),
      ],
      body: ListView(
        controller: _listScrollController,
        padding: catalogContentPadding(context, hasFab: false),
        children: [
          CatalogFilterBar(
            searchHint: s.t('searchByName'),
            resetLabel: s.t('reset'),
            controller: _searchInput,
            onSearch: _handleSearch,
            onReset: _handleReset,
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loading)
            const CatalogListSkeleton(itemCount: 6)
          else if (visibleCategories.isEmpty)
            MenuEmptyState(
              icon: Icons.category_outlined,
              title: isSearching ? s.t('noSearchResultsCategories') : s.t('noCategories'),
              subtitle: isSearching ? null : s.t('noCategoriesDescription'),
              actionLabel: null,
              onAction: null,
            )
          else
            responsiveCatalogList(
              context: context,
              itemCount: visibleCategories.length,
              itemBuilder: (context, index) {
                final cat = visibleCategories[index];
                final isHighlighted = highlightCategoryId == cat.id;
                return CategoryListCard(
                  name: cat.localizedName(locale),
                  imageUrl: cat.image ?? '',
                  isActive: cat.isActive,
                  statusLabel: cat.isActive ? s.t('active') : s.t('inactive'),
                  highlighted: isHighlighted,
                  updatedBadgeLabel:
                      isHighlighted ? s.t('recentlyUpdated') : null,
                  onEdit: () async {
                    final savedCategoryId = await context.push<int?>(
                      '/menus/${widget.menuId}/categories/${cat.id}/edit',
                    );
                    await _reloadAfterCategorySave(savedCategoryId);
                  },
                  onDelete: () => _deleteCategory(cat),
                );
              },
            ),
          CatalogPaginationBar(
            page: _page.clamp(1, totalPages),
            totalPages: totalPages,
            onPageChanged: (page) => setState(() => _page = page),
            previousLabel: s.t('paginationPrevious'),
            nextLabel: s.t('paginationNext'),
          ),
        ],
      ),
    );
  }
}
