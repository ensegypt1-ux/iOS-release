import 'dart:async';

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../catalog_responsive.dart';
import '../app_button.dart';

/// Page header for dashboard list pages.
class DashboardPageHeader extends StatelessWidget {
  const DashboardPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.backLabel,
    this.onBack,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.primaryIcon = Icons.add_circle_outline,
    this.showTitle = true,
    this.showPrimaryAction = true,
  });

  final String title;
  final String subtitle;
  final String? backLabel;
  final VoidCallback? onBack;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final IconData primaryIcon;
  final bool showTitle;
  final bool showPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final showActionsRow =
        (backLabel != null && onBack != null) ||
        (showPrimaryAction &&
            primaryActionLabel != null &&
            onPrimaryAction != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle) ...[
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
        ],
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        if (showActionsRow) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (backLabel != null && onBack != null)
                AppSecondaryButton(label: backLabel!, onPressed: onBack),
              if (showPrimaryAction &&
                  primaryActionLabel != null &&
                  onPrimaryAction != null)
                SizedBox(
                  width: isTabletLayout(context) ? null : double.infinity,
                  child: AppPrimaryButton(
                    label: primaryActionLabel!,
                    onPressed: onPrimaryAction,
                    compact: true,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Compact search row — submit on enter, clear icon when text present.
class CatalogFilterBar extends StatefulWidget {
  const CatalogFilterBar({
    super.key,
    required this.searchHint,
    required this.resetLabel,
    required this.controller,
    required this.onSearch,
    required this.onReset,
    this.textDirection = TextDirection.ltr,
  });

  final String searchHint;
  final String resetLabel;
  final TextEditingController controller;
  final void Function(String query) onSearch;
  final VoidCallback onReset;
  final TextDirection textDirection;

  @override
  State<CatalogFilterBar> createState() => _CatalogFilterBarState();
}

class _CatalogFilterBarState extends State<CatalogFilterBar> {
  Timer? _debounce;
  String _lastSubmitted = '';

  @override
  void initState() {
    super.initState();
    _lastSubmitted = widget.controller.text.trim();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _submitSearch(String query) {
    final trimmed = query.trim();
    if (trimmed == _lastSubmitted) return;
    _lastSubmitted = trimmed;
    widget.onSearch(trimmed);
  }

  void _onTextChanged() {
    setState(() {});
    final trimmed = widget.controller.text.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _submitSearch(trimmed);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _lastSubmitted = '';
    widget.controller.clear();
    widget.onReset();
  }

  @override
  void didUpdateWidget(CatalogFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
      _lastSubmitted = widget.controller.text.trim();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.trim().isNotEmpty;
    final isRtl = widget.textDirection == TextDirection.rtl;

    return Directionality(
      textDirection: widget.textDirection,
      child: TextField(
        controller: widget.controller,
        onSubmitted: (_) {
          _debounce?.cancel();
          _submitSearch(widget.controller.text);
        },
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: 13,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: widget.searchHint,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 8,
          ),
          prefixIcon: isRtl ? null : const Icon(Icons.search_rounded, size: 20),
          prefixIconConstraints: const BoxConstraints(minWidth: 40),
          suffixIcon: hasText
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  tooltip: widget.resetLabel,
                  onPressed: _clearSearch,
                )
              : (isRtl
                    ? IconButton(
                        icon: const Icon(Icons.search_rounded, size: 20),
                        onPressed: () {
                          _debounce?.cancel();
                          _submitSearch(widget.controller.text);
                        },
                      )
                    : null),
          filled: true,
          fillColor: AppColors.background,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.input),
            borderSide: BorderSide(
              color: AppColors.border.withValues(alpha: 0.85),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.input),
            borderSide: const BorderSide(
              color: AppColors.accentPurple,
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class ItemsCatalogFilterBar extends StatefulWidget {
  const ItemsCatalogFilterBar({
    super.key,
    required this.searchHint,
    required this.resetLabel,
    required this.categoryLabel,
    required this.allCategoriesLabel,
    required this.availableLabel,
    required this.unavailableLabel,
    required this.allStatusLabel,
    required this.filtersLabel,
    required this.searchController,
    required this.categoryId,
    required this.categories,
    required this.categoryNames,
    required this.availability,
    required this.onSearch,
    required this.onReset,
    required this.onCategoryChanged,
    required this.onAvailabilityChanged,
    this.textDirection = TextDirection.ltr,
  });

  final String searchHint;
  final String resetLabel;
  final String categoryLabel;
  final String allCategoriesLabel;
  final String availableLabel;
  final String unavailableLabel;
  final String allStatusLabel;
  final String filtersLabel;
  final TextEditingController searchController;
  final int? categoryId;
  final List<int> categories;
  final Map<int, String> categoryNames;
  final String? availability;
  final void Function(String query) onSearch;
  final VoidCallback onReset;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<String?> onAvailabilityChanged;
  final TextDirection textDirection;

  @override
  State<ItemsCatalogFilterBar> createState() => _ItemsCatalogFilterBarState();
}

class _ItemsCatalogFilterBarState extends State<ItemsCatalogFilterBar> {
  bool _expanded = false;
  bool _tabletExpansionApplied = false;

  bool get _hasActiveFilters =>
      widget.categoryId != null || widget.availability != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_tabletExpansionApplied && isTabletLayout(context)) {
      _expanded = true;
      _tabletExpansionApplied = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: CatalogFilterBar(
                searchHint: widget.searchHint,
                resetLabel: widget.resetLabel,
                controller: widget.searchController,
                onSearch: widget.onSearch,
                onReset: widget.onReset,
                textDirection: widget.textDirection,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Material(
              color: _hasActiveFilters || _expanded
                  ? AppColors.softPurple.withValues(alpha: 0.5)
                  : AppColors.background,
              borderRadius: BorderRadius.circular(AppRadii.input),
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(AppRadii.input),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.input),
                    border: Border.all(
                      color: _hasActiveFilters
                          ? AppColors.accentPurple.withValues(alpha: 0.35)
                          : AppColors.border.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Icon(
                    _expanded
                        ? Icons.filter_list_off_rounded
                        : Icons.filter_list_rounded,
                    size: 18,
                    color: _hasActiveFilters
                        ? AppColors.accentPurple
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_expanded) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.categoryLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          _CompactDropdown<int?>(
            value: widget.categoryId,
            items: [
              DropdownMenuItem<int?>(
                value: null,
                child: Text(
                  widget.allCategoriesLabel,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              ...widget.categories.map(
                (id) => DropdownMenuItem<int?>(
                  value: id,
                  child: Text(
                    widget.categoryNames[id] ?? '$id',
                    style: const TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: widget.onCategoryChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.filtersLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          _CompactDropdown<String?>(
            value: widget.availability,
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  widget.allStatusLabel,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              DropdownMenuItem<String?>(
                value: 'true',
                child: Text(
                  widget.availableLabel,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              DropdownMenuItem<String?>(
                value: 'false',
                child: Text(
                  widget.unavailableLabel,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
            onChanged: widget.onAvailabilityChanged,
          ),
        ],
      ],
    );
  }
}

class _CompactDropdown<T> extends StatelessWidget {
  const _CompactDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        filled: true,
        fillColor: AppColors.background,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(
            color: AppColors.border.withValues(alpha: 0.85),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(
            color: AppColors.accentPurple,
            width: 1.2,
          ),
        ),
      ),
      items: items,
      onChanged: onChanged,
    );
  }
}

class CatalogPaginationBar extends StatelessWidget {
  const CatalogPaginationBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPageChanged,
    required this.previousLabel,
    required this.nextLabel,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onPageChanged;
  final String previousLabel;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();

    final safePage = page.clamp(1, totalPages);
    final canGoPrev = safePage > 1;
    final canGoNext = safePage < totalPages;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentPurple.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PaginationNavButton(
                icon: Icons.navigate_before_rounded,
                label: previousLabel,
                enabled: canGoPrev,
                onTap: () => onPageChanged(safePage - 1),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                constraints: const BoxConstraints(minWidth: 72),
                decoration: BoxDecoration(
                  color: AppColors.softPurple.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.accentPurple.withValues(alpha: 0.18),
                  ),
                ),
                child: Text(
                  '$safePage / $totalPages',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              _PaginationNavButton(
                icon: Icons.navigate_next_rounded,
                label: nextLabel,
                enabled: canGoNext,
                onTap: () => onPageChanged(safePage + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaginationNavButton extends StatelessWidget {
  const _PaginationNavButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: enabled
              ? AppColors.pageBackground
              : AppColors.pageBackground.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(10),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: enabled
                      ? AppColors.border
                      : AppColors.border.withValues(alpha: 0.5),
                ),
              ),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  icon,
                  size: 22,
                  color: enabled ? AppColors.textPrimary : AppColors.textSubtle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogListSkeleton extends StatelessWidget {
  const CatalogListSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        itemCount,
        (i) => Padding(
          padding: EdgeInsets.only(
            bottom: i < itemCount - 1 ? AppSpacing.sm : 0,
          ),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.border.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
          ),
        ),
      ),
    );
  }
}
