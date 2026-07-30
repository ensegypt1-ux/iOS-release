import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../models/pexels_photo.dart';
import '../../theme/app_theme.dart';
import 'ens_network_image.dart';
import 'ensmenu_notification.dart';

/// Bottom sheet for Pexels image search (mirrors web `PexelsImagePickerModal`).
class PexelsImagePickerSheet extends ConsumerStatefulWidget {
  const PexelsImagePickerSheet({
    super.key,
    required this.defaultQuery,
    required this.locale,
  });

  final String defaultQuery;
  final String locale;

  static Future<String?> show(
    BuildContext context, {
    required String locale,
    required String defaultQuery,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          PexelsImagePickerSheet(locale: locale, defaultQuery: defaultQuery),
    );
  }

  @override
  ConsumerState<PexelsImagePickerSheet> createState() =>
      _PexelsImagePickerSheetState();
}

class _PexelsImagePickerSheetState
    extends ConsumerState<PexelsImagePickerSheet> {
  static const _debounceMs = 700;
  static const _minQueryLength = 2;

  final _queryController = TextEditingController();
  Timer? _debounce;
  List<PexelsPhoto> _photos = [];
  bool _searching = false;
  bool _searchCompleted = false;
  int? _selectingId;

  @override
  void initState() {
    super.initState();
    _queryController.text = widget.defaultQuery.trim();
    _queryController.addListener(_onQueryChanged);
    if (_queryController.text.trim().length >= _minQueryLength) {
      _scheduleSearch(_queryController.text.trim());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    final trimmed = _queryController.text.trim();
    if (trimmed.length < _minQueryLength) {
      _debounce?.cancel();
      setState(() {
        _photos = [];
        _searching = false;
        _searchCompleted = false;
      });
      return;
    }
    _scheduleSearch(trimmed);
  }

  void _scheduleSearch(String query) {
    _debounce?.cancel();
    setState(() {
      _searching = true;
      _searchCompleted = false;
    });
    _debounce = Timer(const Duration(milliseconds: _debounceMs), () {
      _runSearch(query);
    });
  }

  Future<void> _runSearch(String query) async {
    try {
      final result = await ref
          .read(imageSearchRepositoryProvider)
          .search(query: query);
      if (!mounted) return;
      setState(() {
        _photos = result.photos;
        _searching = false;
        _searchCompleted = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _photos = [];
        _searching = false;
        _searchCompleted = true;
      });
      EnsmenuNotification.error(context, e.toString());
    }
  }

  Future<void> _selectPhoto(PexelsPhoto photo) async {
    if (_selectingId != null) return;
    setState(() => _selectingId = photo.id);
    await Future<void>.delayed(Duration.zero);
    if (mounted) {
      Navigator.of(context).pop(photo.displayUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.locale);
    final trimmed = _queryController.text.trim();
    final queryReady = trimmed.length >= _minQueryLength;
    final showLoading = _searching || (queryReady && !_searchCompleted);
    final showNoResults =
        _searchCompleted && queryReady && _photos.isEmpty && !_searching;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('pexelsSearchTitle'),
                              softWrap: true,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.t('pexelsSearchHint'),
                              softWrap: true,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: TextField(
                    controller: _queryController,
                    autofocus: widget.defaultQuery.trim().isEmpty,
                    style: const TextStyle(fontSize: 13),
                    scrollPadding: EdgeInsets.only(
                      bottom: 80 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    decoration: InputDecoration(
                      hintText: s.t('pexelsSearchPlaceholder'),
                      isDense: true,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: showLoading
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                s.t('pexelsSearching'),
                                softWrap: true,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        )
                      : showNoResults
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              s.t('pexelsNoResults'),
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : _photos.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              s.t('pexelsSearchPlaceholder'),
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : GridView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            AppSpacing.md,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: AppSpacing.sm,
                                mainAxisSpacing: AppSpacing.sm,
                                childAspectRatio: 1,
                              ),
                          itemCount: _photos.length,
                          itemBuilder: (context, index) {
                            final photo = _photos[index];
                            final selecting = _selectingId == photo.id;
                            return _PhotoTile(
                              photo: photo,
                              selecting: selecting,
                              onTap: () => _selectPhoto(photo),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    s.t('pexelsAttribution'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: AppColors.textSubtle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.selecting,
    required this.onTap,
  });

  final PexelsPhoto photo;
  final bool selecting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pageBackground,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: selecting ? null : onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            EnsNetworkImage(
              imageUrl: photo.src.medium.isNotEmpty
                  ? photo.src.medium
                  : photo.src.small,
              fit: BoxFit.cover,
              placeholder: const ColoredBox(
                color: AppColors.pageBackground,
                child: Icon(Icons.broken_image_outlined, size: 20),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Text(
                  photo.photographer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (selecting)
              ColoredBox(
                color: Colors.black.withValues(alpha: 0.45),
                child: const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
