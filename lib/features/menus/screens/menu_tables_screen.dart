import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../core/utils/live_form_validation.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../core/utils/qr_image_export.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/catalog_page_ui.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart' show navigateToProSubscription;
import '../../../shared/widgets/mobile_floating_add_button.dart' show AppBarAddAction;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/tables_repository.dart';
import '../utils/table_delete_flow.dart';

const _kTablesPageSize = 12;

class MenuTablesScreen extends ConsumerStatefulWidget {
  const MenuTablesScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuTablesScreen> createState() => _MenuTablesScreenState();
}

class _MenuTablesScreenState extends ConsumerState<MenuTablesScreen> {
  List<MenuTable> _tables = [];
  String? _menuSlug;
  bool _loading = true;
  String? _error;
  int _page = 1;

  bool get _isProLocked => isProFeatureLocked(
        ref.read(authControllerProvider).user?.subscription,
        ProFeatureKey.tables,
      );

  int get _totalPages {
    if (_tables.isEmpty) return 1;
    return (_tables.length / _kTablesPageSize).ceil();
  }

  List<MenuTable> get _pageTables {
    if (_tables.isEmpty) return const [];
    final safePage = _page.clamp(1, _totalPages);
    final start = (safePage - 1) * _kTablesPageSize;
    final end = (start + _kTablesPageSize).clamp(0, _tables.length);
    return _tables.sublist(start, end);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isProLocked) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ref.read(menusRepositoryProvider).fetchMenuDetail(widget.menuId);
      final tables = await ref.read(tablesRepositoryProvider).fetchTables(widget.menuId);
      if (!mounted) return;
      setState(() {
        _menuSlug = detail.menu.slug;
        _tables = tables;
        _page = 1;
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

  Future<void> _openForm([MenuTable? table]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TableFormSheet(menuId: widget.menuId, table: table),
    );
    if (saved == true) await _load();
  }

  Future<void> _openTableDetail(MenuTable table) async {
    final qrUrl = _menuSlug != null ? buildTableQrUrl(_menuSlug!, table.tableNumber) : '';
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TableDetailSheet(
        table: table,
        qrUrl: qrUrl,
        onEdit: () {
          Navigator.pop(context);
          _openForm(table);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteTable(table);
        },
      ),
    );
  }

  Future<void> _deleteTable(MenuTable table) async {
    final s = AppStrings(ref.read(localeProvider));
    final deleted = await confirmAndDeleteTable(
      context: context,
      ref: ref,
      menuId: widget.menuId,
      tableId: table.id,
      tableNumber: table.tableNumber,
    );
    if (!deleted) return;
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('deleteTableSuccess'))),
      );
    }
  }

  void _onPageChanged(int page) {
    setState(() => _page = page);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    if (_isProLocked) {
      return _proGate(context, s, locale);
    }

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('tablesTab'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: _load,
      additionalAppBarActions: [
        AppBarAddAction(
          label: s.t('addTable'),
          onPressed: () => _openForm(),
        ),
      ],
      body: _buildBody(context, s),
    );
  }

  Widget _proGate(BuildContext context, AppStrings s, String locale) {
    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('tablesTab'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.table_bar_outlined, size: 48),
              const SizedBox(height: 12),
              Text(s.t('proFeatureTables'), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => navigateToProSubscription(
                  context,
                  menuId: widget.menuId,
                ),
                child: Text(s.t('proUpgradeTitle')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppStrings s) {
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
            FilledButton(onPressed: _load, child: Text(s.t('retry'))),
          ],
        ),
      );
    }
    if (_tables.isEmpty) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(Icons.table_bar_outlined, size: 48, color: AppColors.textSubtle),
                  const SizedBox(height: 12),
                  Text(s.t('tablesEmpty'), textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final pageTables = _pageTables;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Text(
              '${s.t('totalTablesLabel')}: ${_tables.length}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 2.15,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final table = pageTables[index];
                final qrUrl = _menuSlug != null
                    ? buildTableQrUrl(_menuSlug!, table.tableNumber)
                    : '';
                return _TableCompactCard(
                  table: table,
                  s: s,
                  hasUrl: qrUrl.isNotEmpty,
                  onTap: () => _openTableDetail(table),
                  onCopy: qrUrl.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: qrUrl));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.t('linkCopied'))),
                          );
                        },
                  onEdit: () => _openForm(table),
                );
              },
              childCount: pageTables.length,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              catalogScrollBottomPadding(context),
            ),
            child: CatalogPaginationBar(
              page: _page,
              totalPages: _totalPages,
              onPageChanged: _onPageChanged,
              previousLabel: s.t('paginationPrevious'),
              nextLabel: s.t('paginationNext'),
            ),
          ),
        ),
      ],
    );
  }
}

class _TableCompactCard extends StatelessWidget {
  const _TableCompactCard({
    required this.table,
    required this.s,
    required this.hasUrl,
    required this.onTap,
    required this.onCopy,
    required this.onEdit,
  });

  final MenuTable table;
  final AppStrings s;
  final bool hasUrl;
  final VoidCallback onTap;
  final VoidCallback? onCopy;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final title = s.t('tableCardTitle').replaceAll('{number}', table.tableNumber);
    final active = table.isActive;

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.softPurple,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.accentPurple.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Icon(
                          hasUrl ? Icons.qr_code_2_rounded : Icons.qr_code_rounded,
                          size: 20,
                          color: hasUrl ? AppColors.accentPurple : AppColors.textSubtle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _TableStatusBadge(
                              label: active ? s.t('tableActive') : s.t('tableInactive'),
                              active: active,
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (onCopy != null)
                    _CompactIconButton(
                      icon: Icons.link_rounded,
                      tooltip: s.t('copyMenuLink'),
                      onTap: onCopy!,
                    ),
                  _CompactIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: s.t('edit'),
                    onTap: onEdit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactIconButton extends StatelessWidget {
  const _CompactIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            onTap();
          },
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 32,
            height: 28,
            child: Icon(icon, size: 16, color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _TableDetailSheet extends ConsumerStatefulWidget {
  const _TableDetailSheet({
    required this.table,
    required this.qrUrl,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuTable table;
  final String qrUrl;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  ConsumerState<_TableDetailSheet> createState() => _TableDetailSheetState();
}

class _TableDetailSheetState extends ConsumerState<_TableDetailSheet> {
  bool _downloading = false;

  Future<void> _copyLink(AppStrings s) async {
    if (widget.qrUrl.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: widget.qrUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('linkCopied'))),
    );
  }

  Future<void> _shareLink() async {
    if (widget.qrUrl.isEmpty) return;
    await SharePlus.instance.share(ShareParams(text: widget.qrUrl));
  }

  Future<void> _downloadQr(AppStrings s) async {
    if (widget.qrUrl.isEmpty || _downloading) return;
    setState(() => _downloading = true);
    try {
      final bytes = await generateQrPngBytes(data: widget.qrUrl);
      if (bytes == null || !mounted) return;

      final safeNumber = widget.table.tableNumber.replaceAll(RegExp(r'[^\w\-]+'), '_');
      final fileName = 'table-$safeNumber-qr.png';
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png', name: fileName)],
          text: widget.qrUrl,
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('qrDownloaded'))),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(localeProvider));
    final table = widget.table;
    final qrUrl = widget.qrUrl;
    final hasUrl = qrUrl.isNotEmpty;
    final active = table.isActive;
    final title = s.t('tableCardTitle').replaceAll('{number}', table.tableNumber);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                _TableStatusBadge(
                  label: active ? s.t('tableActive') : s.t('tableInactive'),
                  active: active,
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (hasUrl) ...[
              Center(
                child: Container(
                  width: 128,
                  height: 128,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.pageBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: QrImageView(
                    data: qrUrl,
                    size: 108,
                    padding: EdgeInsets.zero,
                    gapless: true,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.t('tableQrHint'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  s.t('tableNoMenuUrl'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: widget.onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(s.t('tableManageEdit')),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _TableIconAction(
                    icon: _downloading ? null : Icons.download_outlined,
                    label: s.t('tableDownloadQr'),
                    enabled: hasUrl && !_downloading,
                    onTap: () => _downloadQr(s),
                    child: _downloading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _TableIconAction(
                    icon: Icons.link_rounded,
                    label: s.t('copyMenuLink'),
                    enabled: hasUrl,
                    onTap: () => _copyLink(s),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _TableIconAction(
                    icon: Icons.ios_share_rounded,
                    label: s.t('shareLink'),
                    enabled: hasUrl,
                    onTap: _shareLink,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _TableIconAction(
                    icon: Icons.delete_outline,
                    label: s.t('delete'),
                    enabled: true,
                    onTap: widget.onDelete,
                    destructive: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TableStatusBadge extends StatelessWidget {
  const _TableStatusBadge({
    required this.label,
    required this.active,
    this.compact = false,
  });

  final String label;
  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? AppColors.success.withValues(alpha: 0.12)
        : const Color(0xFFFEF3C7);
    final fg = active ? AppColors.success : const Color(0xFFB45309);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: compact ? 5 : 6, color: fg),
          SizedBox(width: compact ? 3 : 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 9 : 10,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _TableIconAction extends StatelessWidget {
  const _TableIconAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.destructive = false,
    this.child,
  });

  final IconData? icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool destructive;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.error : AppColors.textSecondary;

    return Tooltip(
      message: label,
      child: Material(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: destructive
                    ? AppColors.error.withValues(alpha: 0.25)
                    : AppColors.border,
              ),
            ),
            child: child ??
                Icon(
                  icon,
                  size: 20,
                  color: enabled ? color : AppColors.textSubtle,
                ),
          ),
        ),
      ),
    );
  }
}

class _TableFormSheet extends ConsumerStatefulWidget {
  const _TableFormSheet({required this.menuId, this.table});

  final int menuId;
  final MenuTable? table;

  @override
  ConsumerState<_TableFormSheet> createState() => _TableFormSheetState();
}

class _TableFormSheetState extends ConsumerState<_TableFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _number;
  late bool _isActive;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _number = TextEditingController(text: widget.table?.tableNumber ?? '');
    _isActive = widget.table?.isActive ?? true;
    attachLiveFormListeners([_number], _onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    detachLiveFormListeners([_number], _onFormChanged);
    _number.dispose();
    super.dispose();
  }

  bool _canSubmit(AppStrings s) {
    if (_saving) return false;
    return validateTableNumber(
          _number.text,
          requiredMsg: s.t('tableNumberInvalid'),
        ) ==
        null;
  }

  Future<void> _save() async {
    final s = AppStrings(ref.read(localeProvider));
    if (!_canSubmit(s)) {
      _formKey.currentState?.validate();
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final num = sanitizeTableNumberInput(_number.text).trim();
      final repo = ref.read(tablesRepositoryProvider);
      if (widget.table != null) {
        await repo.updateTable(widget.menuId, widget.table!.id,
            tableNumber: num, isActive: _isActive);
      } else {
        await repo.createTable(widget.menuId, tableNumber: num, isActive: _isActive);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final table = widget.table;
    if (table == null || _saving) return;

    final s = AppStrings(ref.read(localeProvider));
    final deleted = await confirmAndDeleteTable(
      context: context,
      ref: ref,
      menuId: widget.menuId,
      tableId: table.id,
      tableNumber: table.tableNumber,
    );
    if (!deleted || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('deleteTableSuccess'))),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(localeProvider));
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final canSubmit = _canSubmit(s);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.table != null ? s.t('editTableTitle') : s.t('addTable'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _number,
              decoration: InputDecoration(labelText: s.t('tableNumberLabel')),
              onChanged: (v) {
                final sanitized = sanitizeTableNumberInput(v);
                if (sanitized != v) {
                  _number.value = TextEditingValue(
                    text: sanitized,
                    selection: TextSelection.collapsed(offset: sanitized.length),
                  );
                }
              },
              validator: (v) => validateTableNumber(v, requiredMsg: s.t('tableNumberInvalid')),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('tableActive')),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: canSubmit ? _save : null,
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(s.t('saveChanges')),
            ),
            if (widget.table != null) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                label: Text(
                  s.t('deleteTableButton'),
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
