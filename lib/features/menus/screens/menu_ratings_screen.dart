import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/ratings_repository.dart';

class MenuRatingsScreen extends ConsumerStatefulWidget {
  const MenuRatingsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuRatingsScreen> createState() => _MenuRatingsScreenState();
}

class _MenuRatingsScreenState extends ConsumerState<MenuRatingsScreen> {
  static const _pageSize = 20;

  final _searchController = TextEditingController();
  final _ratings = <MenuRating>[];
  RatingsSummary _summary = const RatingsSummary();
  var _page = 1;
  var _totalPages = 1;
  var _loading = true;
  String? _error;
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _load(1);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final next = _searchController.text.trim();
      if (next == _debouncedQuery) return;
      setState(() => _debouncedQuery = next);
      _load(1);
    });
  }

  Future<void> _load(int page, {bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await ref
          .read(ratingsRepositoryProvider)
          .fetchRatings(
            menuId: widget.menuId,
            page: page,
            limit: _pageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
          );
      if (!mounted) return;
      setState(() {
        _page = page;
        _ratings
          ..clear()
          ..addAll(result.ratings);
        _summary = result.summary;
        _totalPages = result.totalPages == 0 ? 1 : result.totalPages;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  String _formatDate(String? raw, String locale) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return DateFormat.yMMMd(locale).add_jm().format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('ratingsTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: () => _load(_page, silent: true),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: shellTabContentPadding(context).copyWith(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RatingsSummaryCard(summary: _summary, s: s),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: s.t('ratingsSearchPlaceholder'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(context, s, locale)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppStrings s, String locale) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => _load(1), child: Text(s.t('retry'))),
          ],
        ),
      );
    }
    if (_ratings.isEmpty) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.star_outline_rounded,
            title: s.t('ratingsEmpty'),
            subtitle: s.t('ratingsEmptyDescription'),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: shellTabContentPadding(context),
      itemCount: _ratings.length + (_totalPages > 1 ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index >= _ratings.length) {
          return _RatingsPaginationBar(
            page: _page,
            totalPages: _totalPages,
            s: s,
            onPageChange: (p) => _load(p),
          );
        }
        final rating = _ratings[index];
        return _RatingCard(
          rating: rating,
          s: s,
          dateLabel: _formatDate(rating.createdAt, locale),
        );
      },
    );
  }
}

class _RatingsSummaryCard extends StatelessWidget {
  const _RatingsSummaryCard({required this.summary, required this.s});

  final RatingsSummary summary;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.star_rounded, color: Color(0xFFB45309)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.average.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  s.t('ratingsAverageOutOf5'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            s.t('ratingsTotalCount').replaceAll('{count}', '${summary.total}'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.accentPurple,
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({
    required this.rating,
    required this.s,
    required this.dateLabel,
  });

  final MenuRating rating;
  final AppStrings s;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final name = rating.customerName?.trim();
    final phone = rating.customerPhone?.trim();
    final email = rating.customerEmail?.trim();
    final comment = rating.comment?.trim();
    final hasName = name != null && name.isNotEmpty;
    final hasPhone = phone != null && phone.isNotEmpty;
    final hasEmail = email != null && email.isNotEmpty;
    final hasComment = comment != null && comment.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RatingHeaderRow(name: hasName ? name : null, stars: rating.stars),
          const SizedBox(height: 8),
          _RatingContactDetails(
            phone: hasPhone ? phone : null,
            email: hasEmail ? email : null,
            emailFallback: s.t('ratingsEmailUnavailable'),
          ),
          if (hasComment) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Text(
                comment,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          if (dateLabel.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              dateLabel,
              softWrap: true,
              style: const TextStyle(
                fontSize: 11,
                height: 1.3,
                color: AppColors.textSubtle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RatingHeaderRow extends StatelessWidget {
  const _RatingHeaderRow({required this.name, required this.stars});

  final String? name;
  final int stars;

  static const _starSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackVertically = isCompactPhone(context) || textScale >= 1.35;

    final nameWidget = name == null
        ? null
        : Text(
            name!,
            softWrap: true,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: AppColors.textPrimary,
            ),
          );

    final starsWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < stars ? Icons.star_rounded : Icons.star_border_rounded,
          size: _starSize,
          color: const Color(0xFFF59E0B),
        );
      }),
    );

    if (nameWidget == null) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: starsWidget,
      );
    }

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          nameWidget,
          const SizedBox(height: 6),
          Align(alignment: AlignmentDirectional.centerEnd, child: starsWidget),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: nameWidget),
        const SizedBox(width: 10),
        starsWidget,
      ],
    );
  }
}

class _RatingContactDetails extends StatelessWidget {
  const _RatingContactDetails({
    required this.phone,
    required this.email,
    required this.emailFallback,
  });

  final String? phone;
  final String? email;
  final String emailFallback;

  @override
  Widget build(BuildContext context) {
    final emailText = email ?? emailFallback;
    final emailAvailable = email != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (phone != null)
          Text(
            phone!,
            softWrap: true,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
        if (phone != null) const SizedBox(height: 2),
        Text(
          emailText,
          softWrap: true,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            height: 1.35,
            color: emailAvailable
                ? AppColors.textSecondary
                : AppColors.textSubtle,
          ),
        ),
      ],
    );
  }
}

class _RatingsPaginationBar extends StatelessWidget {
  const _RatingsPaginationBar({
    required this.page,
    required this.totalPages,
    required this.s,
    required this.onPageChange,
  });

  final int page;
  final int totalPages;
  final AppStrings s;
  final ValueChanged<int> onPageChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s
                  .t('paginationPageLabel')
                  .replaceAll('{page}', '$page')
                  .replaceAll('{total}', '$totalPages'),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          IconButton(
            onPressed: page > 1 ? () => onPageChange(page - 1) : null,
            icon: const Icon(Icons.chevron_left),
            tooltip: s.t('paginationPrevious'),
          ),
          IconButton(
            onPressed: page < totalPages ? () => onPageChange(page + 1) : null,
            icon: const Icon(Icons.chevron_right),
            tooltip: s.t('paginationNext'),
          ),
        ],
      ),
    );
  }
}
