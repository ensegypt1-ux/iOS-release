import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../config/env.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';
import '../../profile/data/delivery_settings_repository.dart';
import 'branch_location_map_picker.dart';

Future<bool?> showBranchFormSheet(
  BuildContext context, {
  required int menuId,
  MenuBranch? branch,
  String? defaultNameAr,
  String? defaultNameEn,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pageBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => BranchFormSheet(
      menuId: menuId,
      branch: branch,
      defaultNameAr: defaultNameAr,
      defaultNameEn: defaultNameEn,
    ),
  );
}

enum _BranchField {
  location,
  nameAr,
  nameEn,
  phone,
  basePrice,
  pricePerKm,
  maxRadius,
}

class BranchFormSheet extends ConsumerStatefulWidget {
  const BranchFormSheet({
    super.key,
    required this.menuId,
    this.branch,
    this.defaultNameAr,
    this.defaultNameEn,
  });

  final int menuId;
  final MenuBranch? branch;
  final String? defaultNameAr;
  final String? defaultNameEn;

  @override
  ConsumerState<BranchFormSheet> createState() => _BranchFormSheetState();
}

class _BranchFormSheetState extends ConsumerState<BranchFormSheet> {
  final _scrollController = ScrollController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _phone = TextEditingController();
  final _basePrice = TextEditingController();
  final _pricePerKm = TextEditingController();
  final _maxRadiusKm = TextEditingController();

  final _locationKey = GlobalKey();
  final _nameArKey = GlobalKey();
  final _nameEnKey = GlobalKey();
  final _phoneKey = GlobalKey();
  final _basePriceKey = GlobalKey();
  final _pricePerKmKey = GlobalKey();
  final _maxRadiusKey = GlobalKey();

  final _nameArFocus = FocusNode();
  final _nameEnFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _basePriceFocus = FocusNode();
  final _pricePerKmFocus = FocusNode();
  final _maxRadiusFocus = FocusNode();

  double? _latitude;
  double? _longitude;
  bool _attemptedSubmit = false;
  bool _saving = false;
  String? _clientValidationSummary;
  String? _serverError;

  bool get _isEdit => widget.branch != null;

  bool get _locationSet =>
      _latitude != null &&
      _longitude != null &&
      _latitude!.isFinite &&
      _longitude!.isFinite;

  DeliverySettingsRepository get _repo =>
      ref.read(deliverySettingsRepositoryProvider);

  @override
  void initState() {
    super.initState();
    for (final c in [
      _nameAr,
      _nameEn,
      _phone,
      _basePrice,
      _pricePerKm,
      _maxRadiusKm,
    ]) {
      c.addListener(_onChanged);
    }

    final branch = widget.branch;
    if (branch != null) {
      _nameAr.text = branch.nameAr;
      _nameEn.text = branch.nameEn;
      _phone.text = branch.phone ?? '';
      _basePrice.text = branch.deliveryBasePrice?.toString() ?? '';
      _pricePerKm.text = branch.deliveryPricePerKm?.toString() ?? '';
      _maxRadiusKm.text = branch.maxDeliveryRadiusKm?.toString() ?? '10';
      _latitude = branch.latitude;
      _longitude = branch.longitude;
    } else {
      // Web parity: default branch names from the menu.
      _nameAr.text = widget.defaultNameAr?.trim() ?? '';
      _nameEn.text = widget.defaultNameEn?.trim() ?? '';
      _maxRadiusKm.text = '10';
      _latitude = kDefaultBranchLatitude;
      _longitude = kDefaultBranchLongitude;
    }
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {
      if (_attemptedSubmit) {
        _clientValidationSummary = null;
      }
      _serverError = null;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _nameAr,
      _nameEn,
      _phone,
      _basePrice,
      _pricePerKm,
      _maxRadiusKm,
    ]) {
      c.removeListener(_onChanged);
      c.dispose();
    }
    _scrollController.dispose();
    _nameArFocus.dispose();
    _nameEnFocus.dispose();
    _phoneFocus.dispose();
    _basePriceFocus.dispose();
    _pricePerKmFocus.dispose();
    _maxRadiusFocus.dispose();
    super.dispose();
  }

  void _onLocationChange(LatLng target) {
    setState(() {
      _latitude = target.latitude;
      _longitude = target.longitude;
      _serverError = null;
      if (_attemptedSubmit) {
        _clientValidationSummary = null;
      }
    });
  }

  String? _errorFor(_BranchField field, AppStrings s) {
    if (!_attemptedSubmit) return null;

    switch (field) {
      case _BranchField.location:
        if (!kGoogleMapsSdkEnabled) return s.t('branchMapsUnavailable');
        if (!_locationSet) return s.t('deliverySettingsLocationRequired');
        return null;
      case _BranchField.nameAr:
        return validateRequired(_nameAr.text, s.t('deliverySettingsRequired'));
      case _BranchField.nameEn:
        return validateRequired(_nameEn.text, s.t('deliverySettingsRequired'));
      case _BranchField.phone:
        return validateOptionalPhone(
          _phone.text,
          invalidMsg: s.t('phoneInvalid'),
        );
      case _BranchField.basePrice:
        return _validateNonNegativeRequired(_basePrice.text, s);
      case _BranchField.pricePerKm:
        return _validateNonNegativeRequired(_pricePerKm.text, s);
      case _BranchField.maxRadius:
        return _validatePositiveRequired(_maxRadiusKm.text, s);
    }
  }

  String? _validateNonNegativeRequired(String raw, AppStrings s) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return s.t('deliverySettingsRequired');
    final parsed = parseFiniteNumber(trimmed);
    if (parsed == null) return s.t('branchNumberInvalid');
    if (parsed < 0) return s.t('branchNumberNegative');
    return null;
  }

  String? _validatePositiveRequired(String raw, AppStrings s) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return s.t('deliverySettingsRequired');
    final parsed = parseFiniteNumber(trimmed);
    if (parsed == null) return s.t('branchNumberInvalid');
    if (parsed < 0) return s.t('branchNumberNegative');
    if (parsed <= 0) return s.t('branchMaxRadiusRequired');
    return null;
  }

  bool _isFormValid(AppStrings s) {
    for (final field in _BranchField.values) {
      if (_errorFor(field, s) != null) return false;
    }
    return true;
  }

  _BranchField? _firstInvalidField(AppStrings s) {
    for (final field in _BranchField.values) {
      if (_errorFor(field, s) != null) return field;
    }
    return null;
  }

  void _focusFirstInvalid(AppStrings s) {
    final field = _firstInvalidField(s);
    if (field == null) return;

    final key = switch (field) {
      _BranchField.location => _locationKey,
      _BranchField.nameAr => _nameArKey,
      _BranchField.nameEn => _nameEnKey,
      _BranchField.phone => _phoneKey,
      _BranchField.basePrice => _basePriceKey,
      _BranchField.pricePerKm => _pricePerKmKey,
      _BranchField.maxRadius => _maxRadiusKey,
    };

    final focus = switch (field) {
      _BranchField.location => null,
      _BranchField.nameAr => _nameArFocus,
      _BranchField.nameEn => _nameEnFocus,
      _BranchField.phone => _phoneFocus,
      _BranchField.basePrice => _basePriceFocus,
      _BranchField.pricePerKm => _pricePerKmFocus,
      _BranchField.maxRadius => _maxRadiusFocus,
    };

    focus?.requestFocus();

    final context = key.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.12,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  Future<void> _save() async {
    if (_saving) return;

    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);

    setState(() {
      _attemptedSubmit = true;
      _clientValidationSummary = null;
      _serverError = null;
    });

    // Recompute with _attemptedSubmit=true for error display.
    if (!_isFormValid(s)) {
      setState(() {
        _clientValidationSummary = s.t('branchFormFixErrors');
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusFirstInvalid(s);
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);

    final payload = DeliverySettingsRepository.buildBranchPayload(
      nameAr: _nameAr.text,
      nameEn: _nameEn.text,
      phone: _phone.text,
      latText: _latitude!.toString(),
      lonText: _longitude!.toString(),
      basePriceText: _basePrice.text,
      pricePerKmText: _pricePerKm.text,
      maxRadiusKmText: _maxRadiusKm.text,
    );

    try {
      if (_isEdit) {
        await _repo.updateBranch(
          widget.menuId,
          widget.branch!.id,
          payload: payload,
        );
      } else {
        await _repo.createBranch(widget.menuId, payload: payload);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _serverError = e.toString());
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          // Keep server error visible near the save action.
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        });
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
        softWrap: true,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.error,
          height: 1.35,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';

    final locationError = _errorFor(_BranchField.location, s);
    final nameArError = _errorFor(_BranchField.nameAr, s);
    final nameEnError = _errorFor(_BranchField.nameEn, s);
    final phoneError = _errorFor(_BranchField.phone, s);
    final basePriceError = _errorFor(_BranchField.basePrice, s);
    final pricePerKmError = _errorFor(_BranchField.pricePerKm, s);
    final maxRadiusError = _errorFor(_BranchField.maxRadius, s);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEdit ? s.t('branchEditTitle') : s.t('branchAddTitle'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyedSubtree(
                      key: _locationKey,
                      child: FormSectionCard(
                        title: s.t('branchLocationTitle'),
                        subtitle: s.t('branchLocationSubtitle'),
                        leadingIcon: Icons.map_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BranchLocationMapPicker(
                              latitude: _latitude,
                              longitude: _longitude,
                              onLocationChange: _onLocationChange,
                              strings: s,
                              locale: locale,
                              disabled: _saving,
                            ),
                            if (locationError != null)
                              _fieldError(locationError),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FormSectionCard(
                      title: s.t('branchDetailsTitle'),
                      leadingIcon: Icons.storefront_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KeyedSubtree(
                            key: _nameArKey,
                            child: AppTextFormField(
                              label: s.t('deliverySettingsNameAr'),
                              controller: _nameAr,
                              focusNode: _nameArFocus,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              textInputAction: TextInputAction.next,
                              errorText: nameArError,
                              onFieldSubmitted: (_) =>
                                  _nameEnFocus.requestFocus(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          KeyedSubtree(
                            key: _nameEnKey,
                            child: AppTextFormField(
                              label: s.t('deliverySettingsNameEn'),
                              controller: _nameEn,
                              focusNode: _nameEnFocus,
                              textInputAction: TextInputAction.next,
                              errorText: nameEnError,
                              onFieldSubmitted: (_) =>
                                  _phoneFocus.requestFocus(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          KeyedSubtree(
                            key: _phoneKey,
                            child: AppTextFormField(
                              label: s.t('branchPhone'),
                              controller: _phone,
                              focusNode: _phoneFocus,
                              keyboardType: TextInputType.phone,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              textInputAction: TextInputAction.next,
                              errorText: phoneError,
                              onFieldSubmitted: (_) =>
                                  _basePriceFocus.requestFocus(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FormSectionCard(
                      title: s.t('branchDeliveryPricingTitle'),
                      subtitle: s.t('branchDeliveryPricingSubtitle'),
                      leadingIcon: Icons.local_shipping_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KeyedSubtree(
                            key: _basePriceKey,
                            child: AppTextFormField(
                              label: s.t('branchBasePrice'),
                              controller: _basePrice,
                              focusNode: _basePriceFocus,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              textInputAction: TextInputAction.next,
                              errorText: basePriceError,
                              onFieldSubmitted: (_) =>
                                  _pricePerKmFocus.requestFocus(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          KeyedSubtree(
                            key: _pricePerKmKey,
                            child: AppTextFormField(
                              label: s.t('branchPricePerKm'),
                              controller: _pricePerKm,
                              focusNode: _pricePerKmFocus,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              textInputAction: TextInputAction.next,
                              errorText: pricePerKmError,
                              onFieldSubmitted: (_) =>
                                  _maxRadiusFocus.requestFocus(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          KeyedSubtree(
                            key: _maxRadiusKey,
                            child: AppTextFormField(
                              label: s.t('branchMaxRadiusKm'),
                              controller: _maxRadiusKm,
                              focusNode: _maxRadiusFocus,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              textInputAction: TextInputAction.done,
                              errorText: maxRadiusError,
                              onFieldSubmitted: (_) => _save(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_serverError != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _serverError!,
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                          height: 1.35,
                        ),
                      ),
                    ],
                    // Extra space so fixed Save does not cover the last fields.
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.98),
                border: const Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_clientValidationSummary != null) ...[
                      Text(
                        _clientValidationSummary!,
                        softWrap: true,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    AppPrimaryButton(
                      label: s.t('save'),
                      loading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
