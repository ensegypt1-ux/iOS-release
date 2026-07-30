import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../../profile/data/delivery_settings_repository.dart';

/// Mirrors web `parseFloat(value) || 0`.
double parseDeliveryFieldNumber(String value) =>
    double.tryParse(value.trim()) ?? 0;

Future<bool?> showDeliveryZoneFormSheet(
  BuildContext context, {
  required int menuId,
  DeliveryGovernorate? zone,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pageBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => DeliveryZoneFormSheet(menuId: menuId, zone: zone),
  );
}

class DeliveryZoneFormSheet extends ConsumerStatefulWidget {
  const DeliveryZoneFormSheet({super.key, required this.menuId, this.zone});

  final int menuId;
  final DeliveryGovernorate? zone;

  @override
  ConsumerState<DeliveryZoneFormSheet> createState() =>
      _DeliveryZoneFormSheetState();
}

class _DeliveryZoneFormSheetState extends ConsumerState<DeliveryZoneFormSheet> {
  final _searchQuery = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _price = TextEditingController();

  bool _touched = false;
  bool _saving = false;
  String? _saveError;
  String _lat = '';
  String _lan = '';
  List<NominatimSearchResult> _searchResults = const [];
  bool _isSearching = false;
  Timer? _searchTimer;

  bool get _isEdit => widget.zone != null;

  bool get _locationSet => _lat.trim().isNotEmpty && _lan.trim().isNotEmpty;

  DeliverySettingsRepository get _repo =>
      ref.read(deliverySettingsRepositoryProvider);

  /// Same rules as web `isGovFormValid`.
  bool get _isGovFormValid =>
      _nameAr.text.trim().isNotEmpty &&
      _nameEn.text.trim().isNotEmpty &&
      _lat.trim().isNotEmpty &&
      _lan.trim().isNotEmpty &&
      _price.text.trim().isNotEmpty &&
      parseDeliveryFieldNumber(_price.text) > 0;

  @override
  void initState() {
    super.initState();
    for (final controller in [_searchQuery, _nameAr, _nameEn, _price]) {
      controller.addListener(_onFieldChanged);
    }
    final zone = widget.zone;
    if (zone != null) {
      _nameAr.text = zone.nameAr;
      _nameEn.text = zone.nameEn;
      _price.text = zone.price.toString();
      _lat = zone.lat.toString();
      _lan = zone.lan.toString();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final locale = ref.read(localeProvider);
        _searchQuery.text = locale == 'ar' ? zone.nameAr : zone.nameEn;
      });
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    for (final controller in [_searchQuery, _nameAr, _nameEn, _price]) {
      controller.removeListener(_onFieldChanged);
    }
    _searchQuery.dispose();
    _nameAr.dispose();
    _nameEn.dispose();
    _price.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchTimer?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = const [];
        _isSearching = false;
      });
      return;
    }
    _searchTimer = Timer(const Duration(milliseconds: 600), () async {
      if (!mounted) return;
      setState(() => _isSearching = true);
      final results = await _repo.searchLocations(query);
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  void _selectSearchResult(NominatimSearchResult result) {
    final locale = ref.read(localeProvider);
    final fallback = result.displayName.split(',').first.trim();
    final nameAr = result.nameAr ?? fallback;
    final nameEn = result.nameEn ?? fallback;
    setState(() {
      _saveError = null;
      _nameAr.text = nameAr;
      _nameEn.text = nameEn;
      _lat = result.lat;
      _lan = result.lon;
      _searchQuery.text = locale == 'ar' ? nameAr : nameEn;
      _searchResults = const [];
    });
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Map<String, dynamic> _buildPayload() {
    return DeliverySettingsRepository.buildGovernoratePayload(
      nameAr: _nameAr.text,
      nameEn: _nameEn.text,
      priceText: _price.text,
      latText: _lat,
      lanText: _lan,
    );
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _touched = true;
      _saveError = null;
    });

    if (!_isGovFormValid) return;

    setState(() => _saving = true);
    final payload = _buildPayload();
    try {
      if (_isEdit) {
        await _repo.updateGovernorate(widget.menuId, widget.zone!.id, payload: payload);
      } else {
        await _repo.createGovernorate(widget.menuId, payload: payload);
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saveError = e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _fieldError(String message) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 6),
      child: Text(
        message,
        style: const TextStyle(fontSize: 11, color: AppColors.error),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.96,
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
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.location_on_outlined,
                        color: Color(0xFFD97706),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit
                                ? s.t('deliverySettingsEditTitle')
                                : s.t('deliverySettingsAddTitle'),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.t('deliverySettingsZoneFormSubtitle'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _saving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: s.t('cancel'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    formScrollBottomPadding(context) + keyboardInset,
                  ),
                  children: [
                    if (_saveError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsetsDirectional.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _saveError!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.error,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Text(
                      s.t('deliverySettingsSearchLabel'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _searchQuery.text.isNotEmpty
                              ? AppColors.primary.withValues(alpha: 0.45)
                              : AppColors.border,
                          width: _searchQuery.text.isNotEmpty ? 1.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Padding(
                            padding: EdgeInsetsDirectional.only(start: 14),
                            child: Icon(
                              Icons.search_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _searchQuery,
                              onChanged: _onSearchChanged,
                              style: const TextStyle(fontSize: 15),
                              decoration: InputDecoration(
                                hintText: s.t('deliverySettingsSearchPlaceholder'),
                                hintStyle: const TextStyle(
                                  color: AppColors.textSubtle,
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          if (_isSearching)
                            const Padding(
                              padding: EdgeInsetsDirectional.only(end: 14),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          else if (_locationSet)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 10),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_searchResults.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ..._searchResults.map(
                        (result) => _SearchResultTile(
                          result: result,
                          onTap: () => _selectSearchResult(result),
                        ),
                      ),
                    ] else if (_searchQuery.text.trim().isNotEmpty &&
                        !_isSearching &&
                        !_locationSet)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 10),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.t('deliverySettingsNoResults'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_touched && !_locationSet)
                      _fieldError(s.t('deliverySettingsLocationRequired')),
                    const SizedBox(height: AppSpacing.md),
                    if (_locationSet && !_isEdit)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.t('deliverySettingsLocationSelected'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_locationSet && !_isEdit)
                      const SizedBox(height: AppSpacing.md),
                    AppTextFormField(
                      label: s.t('deliverySettingsNameAr'),
                      controller: _nameAr,
                      hint: s.t('deliverySettingsNameArPlaceholder'),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                    if (_touched && _nameAr.text.trim().isEmpty)
                      _fieldError(s.t('deliverySettingsRequired')),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextFormField(
                      label: s.t('deliverySettingsNameEn'),
                      controller: _nameEn,
                      hint: s.t('deliverySettingsNameEnPlaceholder'),
                    ),
                    if (_touched && _nameEn.text.trim().isEmpty)
                      _fieldError(s.t('deliverySettingsRequired')),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextFormField(
                      label: s.t('deliverySettingsPrice'),
                      controller: _price,
                      hint: s.t('deliverySettingsPricePlaceholder'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!_saving) _save();
                      },
                    ),
                    if (_touched && parseDeliveryFieldNumber(_price.text) <= 0)
                      _fieldError(s.t('deliverySettingsPriceInvalid')),
                  ],
                ),
              ),
              AnimatedPadding(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(bottom: keyboardInset),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.98),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.sm + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: AppPrimaryButton(
                      label: s.t('deliverySettingsSaveZone'),
                      loading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.result, required this.onTap});

  final NominatimSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    result.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.3),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textSubtle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
