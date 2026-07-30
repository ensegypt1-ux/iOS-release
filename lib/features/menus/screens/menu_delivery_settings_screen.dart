import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/dashboard/delete_entity_confirm_dialog.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../../profile/data/delivery_settings_repository.dart';
import '../widgets/branch_form_sheet.dart';
import '../widgets/delivery_zone_card.dart';
import '../widgets/delivery_zone_form_sheet.dart';

class MenuDeliverySettingsScreen extends ConsumerStatefulWidget {
  const MenuDeliverySettingsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuDeliverySettingsScreen> createState() =>
      _MenuDeliverySettingsScreenState();
}

class _MenuDeliverySettingsScreenState
    extends ConsumerState<MenuDeliverySettingsScreen> {
  bool _loading = true;
  bool _loadingZones = true;
  bool _loadingBranches = true;
  bool _savingSettings = false;
  bool _settingsTouched = false;
  int? _deletingZoneId;
  int? _deletingBranchId;

  bool _deliveryOn = false;
  bool _deliveryWhatsAppOn = true;
  DeliveryMode _deliveryMode = DeliveryMode.governorates;
  final _phone = TextEditingController();

  List<DeliveryGovernorate> _zones = const [];
  List<MenuBranch> _branches = const [];

  DeliverySettingsRepository get _repo =>
      ref.read(deliverySettingsRepositoryProvider);

  /// Distance mode and its map pickers are the `advancedDeliveryMaps` feature.
  bool get _canUseDistanceMode => canUseAdvancedDeliveryMaps(
    ref.read(authControllerProvider).user?.subscription,
  );

  bool get _isSettingsValid =>
      !_deliveryWhatsAppOn || _phone.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadingZones = true;
      _loadingBranches = true;
    });
    try {
      final settings = await _repo.fetchSettings(widget.menuId);
      _deliveryOn = settings.deliveryOn;
      _deliveryWhatsAppOn = settings.deliveryWhatsAppOn;
      _deliveryMode = settings.deliveryMode;
      _phone.text = settings.resolvedPhone;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);

    try {
      final zones = await _repo.fetchGovernorates(widget.menuId);
      if (mounted) setState(() => _zones = zones);
    } catch (_) {}
    if (mounted) setState(() => _loadingZones = false);

    try {
      final branches = await _repo.fetchBranches(widget.menuId);
      if (mounted) setState(() => _branches = branches);
    } catch (_) {}
    if (mounted) setState(() => _loadingBranches = false);
  }

  Future<void> _reloadZones({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loadingZones = true);
    try {
      final zones = await _repo.fetchGovernorates(widget.menuId);
      if (mounted) setState(() => _zones = zones);
    } catch (_) {}
    if (!silent && mounted) setState(() => _loadingZones = false);
  }

  Future<void> _reloadBranches({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loadingBranches = true);
    try {
      final branches = await _repo.fetchBranches(widget.menuId);
      if (mounted) setState(() => _branches = branches);
    } catch (_) {}
    if (!silent && mounted) setState(() => _loadingBranches = false);
  }

  Future<void> _openZoneForm([DeliveryGovernorate? zone]) async {
    final saved = await showDeliveryZoneFormSheet(
      context,
      menuId: widget.menuId,
      zone: zone,
    );
    if (saved != true || !mounted) return;

    await _reloadZones(silent: true);
    if (!mounted) return;

    final s = AppStrings(ref.read(localeProvider));
    _showSuccessMessage(
      zone != null
          ? s.t('deliverySettingsZoneUpdated')
          : s.t('deliverySettingsZoneAdded'),
    );
  }

  Future<void> _openBranchForm([MenuBranch? branch]) async {
    String? menuNameAr;
    String? menuNameEn;
    try {
      final detail =
          await ref.read(menusRepositoryProvider).fetchMenuDetail(widget.menuId);
      menuNameAr = detail.menu.nameAr;
      menuNameEn = detail.menu.nameEn;
    } catch (_) {}

    if (!mounted) return;
    final saved = await showBranchFormSheet(
      context,
      menuId: widget.menuId,
      branch: branch,
      defaultNameAr: menuNameAr,
      defaultNameEn: menuNameEn,
    );
    if (saved != true || !mounted) return;
    await _reloadBranches(silent: true);
    if (!mounted) return;
    final s = AppStrings(ref.read(localeProvider));
    _showSuccessMessage(
      branch != null ? s.t('branchUpdated') : s.t('branchAdded'),
    );
  }

  Future<void> _confirmDeleteBranch(MenuBranch branch) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('deleteBranchTitle')),
        content: Text(s.t('deleteBranchMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingBranchId = branch.id);
    try {
      await _repo.deleteBranch(widget.menuId, branch.id);
      await _reloadBranches(silent: true);
      if (mounted) EnsmenuNotification.success(context, s.t('branchDeleted'));
    } catch (e) {
      if (mounted) EnsmenuNotification.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _deletingBranchId = null);
    }
  }

  void _showSuccessMessage(String message) {
    if (!mounted) return;
    EnsmenuNotification.success(context, message);
  }

  void _onSelectMode(DeliveryMode mode) {
    if (mode == DeliveryMode.distance && !_canUseDistanceMode) {
      navigateToProSubscription(context, menuId: widget.menuId);
      return;
    }
    setState(() => _deliveryMode = mode);
  }

  Future<void> _saveSettings() async {
    if (_savingSettings) return;
    setState(() => _settingsTouched = true);
    if (!_isSettingsValid) return;

    setState(() => _savingSettings = true);
    final s = AppStrings(ref.read(localeProvider));
    try {
      await _repo.updateSettings(
        widget.menuId,
        deliveryOn: _deliveryOn,
        deliveryWhatsAppOn: _deliveryWhatsAppOn,
        deliveryPhone: _phone.text.trim(),
        deliveryMode: _deliveryMode,
      );
      final settings = await _repo.fetchSettings(widget.menuId);
      if (mounted) {
        setState(() {
          _deliveryOn = settings.deliveryOn;
          _deliveryWhatsAppOn = settings.deliveryWhatsAppOn;
          _deliveryMode = settings.deliveryMode;
          _phone.text = settings.resolvedPhone;
        });
        _showSuccessMessage(s.t('deliverySettingsSavedSuccess'));
      }
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _savingSettings = false);
    }
  }

  Future<void> _confirmDeleteZone(DeliveryGovernorate zone) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final confirmed = await showDeleteEntityConfirmDialog(
      context: context,
      title: s.t('deliverySettingsDeleteConfirmTitle'),
      message: s.t('deliverySettingsDeleteConfirm'),
      typeConfirmLabel: s.t('deliverySettingsTypeNameToConfirm'),
      confirmPlaceholder: locale == 'ar' ? zone.nameAr : zone.nameEn,
      cancelLabel: s.t('deliverySettingsCancel'),
      confirmDeleteLabel: s.t('deliverySettingsConfirmDelete'),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingZoneId = zone.id);
    try {
      await _repo.deleteGovernorate(widget.menuId, zone.id);
      await _reloadZones(silent: true);
      if (mounted) {
        EnsmenuNotification.success(
          context,
          s.t('deliverySettingsDeleteSuccess'),
        );
      }
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, s.t('deliverySettingsDeleteError'));
      }
    } finally {
      if (mounted) setState(() => _deletingZoneId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final deliveryDisabled = !_deliveryOn;

    return FormScreenScaffold(
      title: s.t('deliverySettingsTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      saveLabel: s.t('save'),
      onSave: _savingSettings || (_settingsTouched && !_isSettingsValid)
          ? null
          : _saveSettings,
      saveLoading: _savingSettings,
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BadgeChip(label: s.t('deliverySettingsBadge')),
                const SizedBox(height: AppSpacing.md),
                FormSectionCard(
                  title: s.t('deliverySettingsStatusTitle'),
                  subtitle: s.t('deliverySettingsStatusSubtitle'),
                  leadingIcon: Icons.delivery_dining_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.t('deliverySettingsStatusTitle'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        value: _deliveryOn,
                        activeThumbColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _deliveryOn = value),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _deliveryOn
                                ? AppColors.success.withValues(alpha: 0.12)
                                : AppColors.pageBackground,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _deliveryOn
                                ? s.t('deliverySettingsEnabledHint')
                                : s.t('deliverySettingsDisabledStatusHint'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _deliveryOn
                                  ? AppColors.success
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (deliveryDisabled) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsetsDirectional.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFE4C4)),
                    ),
                    child: Text(
                      s.t('deliverySettingsDisabledHint'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFB45309),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                if (!deliveryDisabled) ...[
                  const SizedBox(height: AppSpacing.md),
                  FormSectionCard(
                    title: s.t('deliverySettingsContactTitle'),
                    subtitle: s.t('deliverySettingsContactSubtitle'),
                    leadingIcon: Icons.phone_android_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _WhatsAppToggleRow(
                          title: s.t('deliverySettingsWhatsappOrdersTitle'),
                          subtitle: _deliveryWhatsAppOn
                              ? s.t('deliverySettingsWhatsappOrdersOnHint')
                              : s.t('deliverySettingsWhatsappOrdersOffHint'),
                          value: _deliveryWhatsAppOn,
                          onChanged: (value) =>
                              setState(() => _deliveryWhatsAppOn = value),
                        ),
                        if (_deliveryWhatsAppOn) ...[
                          const SizedBox(height: AppSpacing.sm),
                          AppTextFormField(
                            label: s.t('deliverySettingsWhatsapp'),
                            controller: _phone,
                            hint: s.t('deliverySettingsPhonePlaceholder'),
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.left,
                            onChanged: (_) => setState(() {}),
                          ),
                          if (_settingsTouched && _phone.text.trim().isEmpty)
                            _inlineError(
                              s.t('deliverySettingsWhatsappRequired'),
                            )
                          else
                            Padding(
                              padding: const EdgeInsetsDirectional.only(top: 6),
                              child: Text(
                                s.t('deliverySettingsWhatsappHint'),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: const Color(
                                    0xFF25D366,
                                  ).withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                        ] else
                          Padding(
                            padding: const EdgeInsetsDirectional.only(top: 6),
                            child: Text(
                              s.t('deliverySettingsWhatsappDashboardOnlyHint'),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FormSectionCard(
                    title: s.t('deliveryModeTitle'),
                    subtitle: s.t('deliveryModeSubtitle'),
                    leadingIcon: Icons.alt_route_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DeliveryModeOption(
                          title: s.t('deliveryModeGovernorates'),
                          description: s.t('deliveryModeGovernoratesDesc'),
                          icon: Icons.map_outlined,
                          selected: _deliveryMode == DeliveryMode.governorates,
                          locked: false,
                          onTap: () => _onSelectMode(DeliveryMode.governorates),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DeliveryModeOption(
                          title: s.t('deliveryModeDistance'),
                          description: s.t('deliveryModeDistanceDesc'),
                          icon: Icons.social_distance_outlined,
                          selected: _deliveryMode == DeliveryMode.distance,
                          locked: !_canUseDistanceMode,
                          onTap: () => _onSelectMode(DeliveryMode.distance),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_deliveryMode == DeliveryMode.distance &&
                      _canUseDistanceMode)
                    _BranchesSection(
                      s: s,
                      locale: locale,
                      branches: _branches,
                      loading: _loadingBranches,
                      deletingBranchId: _deletingBranchId,
                      onAdd: () => _openBranchForm(),
                      onEdit: (branch) => _openBranchForm(branch),
                      onDelete: _confirmDeleteBranch,
                    )
                  else
                    _DeliveryZonesSection(
                      s: s,
                      locale: locale,
                      zones: _zones,
                      loading: _loadingZones,
                      deletingZoneId: _deletingZoneId,
                      onAdd: () => _openZoneForm(),
                      onEdit: (zone) => _openZoneForm(zone),
                      onDelete: _confirmDeleteZone,
                    ),
                ],
              ],
            ),
    );
  }

  Widget _inlineError(String message) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 6),
      child: Text(
        message,
        style: const TextStyle(fontSize: 11, color: AppColors.error),
      ),
    );
  }
}

class _DeliveryZonesSection extends StatelessWidget {
  const _DeliveryZonesSection({
    required this.s,
    required this.locale,
    required this.zones,
    required this.loading,
    required this.deletingZoneId,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final AppStrings s;
  final String locale;
  final List<DeliveryGovernorate> zones;
  final bool loading;
  final int? deletingZoneId;
  final VoidCallback onAdd;
  final void Function(DeliveryGovernorate zone) onEdit;
  final void Function(DeliveryGovernorate zone) onDelete;

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: s.t('deliverySettingsZonesTitle'),
      subtitle: zones.isEmpty
          ? s.t('deliverySettingsZonesSubtitle')
          : '${s.t('deliverySettingsZonesSubtitle')} · ${s.t('deliverySettingsZonesCount').replaceAll('{count}', '${zones.length}')}',
      leadingIcon: Icons.location_on_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (zones.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: AppPrimaryButton(
                  label: s.t('deliverySettingsZonesAddBtn'),
                  compact: true,
                  onPressed: onAdd,
                ),
              ),
            ),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (zones.isEmpty)
            DeliveryZonesEmptyState(
              title: s.t('deliverySettingsZonesEmpty'),
              subtitle: s.t('deliverySettingsZonesEmptyHint'),
              actionLabel: s.t('deliverySettingsZonesAddBtn'),
              onAction: onAdd,
            )
          else
            ...zones.map(
              (zone) => Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: DeliveryZoneCard(
                  zone: zone,
                  s: s,
                  locale: locale,
                  deleting: deletingZoneId == zone.id,
                  onEdit: () => onEdit(zone),
                  onDelete: () => onDelete(zone),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.delivery_dining_outlined,
              size: 14,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatsAppToggleRow extends StatelessWidget {
  const _WhatsAppToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            activeThumbColor: const Color(0xFF25D366),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _DeliveryModeOption extends StatelessWidget {
  const _DeliveryModeOption({
    required this.title,
    required this.description,
    required this.icon,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary;
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.06)
          : AppColors.pageBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.45)
                  : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.12)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? accent : AppColors.textSubtle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: selected ? accent : AppColors.textPrimary,
                          ),
                        ),
                        if (locked) ...[
                          const SizedBox(width: 6),
                          const _ProBadgeChip(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? accent : Colors.transparent,
                  border: Border.all(
                    color: selected ? accent : AppColors.borderStrong,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProBadgeChip extends StatelessWidget {
  const _ProBadgeChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Color(0xFFB45309),
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _BranchesSection extends StatelessWidget {
  const _BranchesSection({
    required this.s,
    required this.locale,
    required this.branches,
    required this.loading,
    required this.deletingBranchId,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final AppStrings s;
  final String locale;
  final List<MenuBranch> branches;
  final bool loading;
  final int? deletingBranchId;
  final VoidCallback onAdd;
  final void Function(MenuBranch branch) onEdit;
  final void Function(MenuBranch branch) onDelete;

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: s.t('branchesTitle'),
      subtitle: s.t('branchesSubtitle'),
      leadingIcon: Icons.storefront_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (branches.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: AppPrimaryButton(
                  label: s.t('branchAddTitle'),
                  compact: true,
                  onPressed: onAdd,
                ),
              ),
            ),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (branches.isEmpty)
            DeliveryZonesEmptyState(
              title: s.t('branchesEmpty'),
              subtitle: s.t('branchesEmptyHint'),
              actionLabel: s.t('branchAddTitle'),
              onAction: onAdd,
            )
          else
            ...branches.map(
              (branch) => Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: _BranchCard(
                  branch: branch,
                  s: s,
                  locale: locale,
                  deleting: deletingBranchId == branch.id,
                  onEdit: () => onEdit(branch),
                  onDelete: () => onDelete(branch),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({
    required this.branch,
    required this.s,
    required this.locale,
    required this.deleting,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuBranch branch;
  final AppStrings s;
  final String locale;
  final bool deleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isRtl = locale == 'ar';
    final primaryName = isRtl ? branch.nameAr : branch.nameEn;
    final secondaryName = isRtl ? branch.nameEn : branch.nameAr;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  primaryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  secondaryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  branch.isDeliveryConfigured
                      ? s.t('branchDeliveryConfigured')
                      : s.t('branchDeliveryNotConfigured'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: branch.isDeliveryConfigured
                        ? AppColors.success
                        : Colors.orange.shade700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: deleting ? null : onEdit,
          ),
          deleting
              ? const SizedBox(
                  width: 36,
                  height: 36,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  onPressed: onDelete,
                ),
        ],
      ),
    );
  }
}
