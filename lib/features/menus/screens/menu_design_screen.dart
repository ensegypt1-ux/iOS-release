import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../core/utils/mutation_payload.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_templates.dart';
import '../widgets/design_customize_panel.dart';
import '../widgets/design_color_utils.dart';
import '../widgets/design_template_card.dart';

class MenuDesignScreen extends ConsumerStatefulWidget {
  const MenuDesignScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuDesignScreen> createState() => _MenuDesignScreenState();
}

class _MenuDesignScreenState extends ConsumerState<MenuDesignScreen> {
  final _customizeKey = GlobalKey<DesignCustomizePanelState>();
  final _activeCardKey = GlobalKey();

  String _theme = 'default';
  String? _customizingSlug;
  String? _selectingId;
  String? _customizeLoadingSlug;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  Map<String, dynamic>? _originalCustomizationPayload;

  String _menuNameAr = '';
  String _menuNameEn = '';
  String _primary = '#7C3AED';
  String _secondary = '#6366F1';
  String _heroTitleAr = '';
  String _heroTitleEn = '';
  String _heroSubtitleAr = '';
  String _heroSubtitleEn = '';

  List<MenuTemplateInfo> get _templates => templatesForMenu(_theme);

  bool _isThemeLocked(String templateId) {
    final caps = resolveCapabilities(
      ref.read(authControllerProvider).user?.subscription,
    );
    return !caps.isThemeAllowed(templateId);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      final custom = await ref
          .read(menuCustomizationRepositoryProvider)
          .fetch(widget.menuId);
      _theme = detail.menu.theme ?? 'default';
      _menuNameAr = detail.menu.nameAr;
      _menuNameEn = detail.menu.nameEn;
      _primary = formatStoredColorToHex(custom.primaryColor);
      _secondary = formatStoredColorToHex(custom.secondaryColor);
      _heroTitleAr = custom.heroTitleAr;
      _heroTitleEn = custom.heroTitleEn;
      _heroSubtitleAr = custom.heroSubtitleAr;
      _heroSubtitleEn = custom.heroSubtitleEn;
      if (mounted) {
        setState(() => _loading = false);
        _scrollToActiveTemplate();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = e.toString();
        });
      }
    }
  }

  void _scrollToActiveTemplate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _activeCardKey.currentContext;
      if (ctx == null || !ctx.mounted) return;

      final renderObject = ctx.findRenderObject();
      if (renderObject is! RenderBox) return;
      if (!renderObject.attached || !renderObject.hasSize) return;

      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.12,
      );
    });
  }

  MenuTemplateInfo? _templateBySlug(String slug) {
    for (final template in kMenuTemplates) {
      if (template.slug == slug) return template;
    }
    return null;
  }

  Future<void> _selectTemplate(String templateId) async {
    if (_isThemeLocked(templateId)) {
      navigateToProSubscription(context, menuId: widget.menuId);
      return;
    }
    if (_selectingId != null || _saving) return;
    if (templateId == _theme) return;
    setState(() => _selectingId = templateId);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final previousTheme = _theme;
    try {
      await ref.read(menusRepositoryProvider).updateMenu(widget.menuId, {
        'theme': templateId,
      });
      setState(() => _theme = templateId);
      if (mounted) {
        EnsmenuNotification.success(context, s.t('designTemplateSaved'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _theme = previousTheme);
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _selectingId = null);
    }
  }

  Future<void> _openPreview(MenuTemplateInfo template) async {
    final url = templatePreviewUrl(template);
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openCustomize(MenuTemplateInfo template) async {
    if (_isThemeLocked(template.id)) {
      navigateToProSubscription(context, menuId: widget.menuId);
      return;
    }
    if (!template.canEdit) {
      final locale = ref.read(localeProvider);
      final s = AppStrings(locale);
      EnsmenuNotification.warning(context, s.t('designNotEditable'));
      return;
    }

    setState(() => _customizeLoadingSlug = template.slug);
    try {
      if (template.id != _theme) {
        await _selectTemplate(template.id);
      }
      if (mounted) {
        setState(() {
          _customizingSlug = template.slug;
          _originalCustomizationPayload = null;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final panel = _customizeKey.currentState;
          if (!mounted || panel == null) return;
          _originalCustomizationPayload =
              Map<String, dynamic>.from(panel.buildSavePayload());
        });
      }
    } finally {
      if (mounted) setState(() => _customizeLoadingSlug = null);
    }
  }

  Future<void> _saveCustomization() async {
    if (_saving) return;
    if (_customizeKey.currentState == null) return;
    if (_customizeKey.currentState!.hasInvalidEnglishContent()) return;
    if (!_customizeKey.currentState!.validateColors()) return;
    if (_customizeKey.currentState!.hasInvalidColors()) return;

    setState(() => _saving = true);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      final payload = _customizeKey.currentState!.buildSavePayload();
      if (mutationPayloadEquals(payload, _originalCustomizationPayload)) {
        if (mounted) {
          setState(() => _customizingSlug = null);
        }
        return;
      }
      await ref
          .read(menuCustomizationRepositoryProvider)
          .update(widget.menuId, payload);
      _primary = payload['primaryColor']?.toString() ?? _primary;
      _secondary = payload['secondaryColor']?.toString() ?? _secondary;
      _heroTitleAr = payload['heroTitleAr']?.toString() ?? _heroTitleAr;
      _heroTitleEn = payload['heroTitleEn']?.toString() ?? _heroTitleEn;
      _heroSubtitleAr =
          payload['heroSubtitleAr']?.toString() ?? _heroSubtitleAr;
      _heroSubtitleEn =
          payload['heroSubtitleEn']?.toString() ?? _heroSubtitleEn;
      _originalCustomizationPayload = Map<String, dynamic>.from(payload);
      if (mounted) {
        EnsmenuNotification.success(context, s.t('designCustomizationSaved'));
        setState(() => _customizingSlug = null);
      }
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildBrowseBody(String locale) {
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final templates = _templates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.t('designSubtitle'),
          textAlign: isRtl ? TextAlign.right : TextAlign.left,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (templates.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              s.t('designTemplateHelper'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          for (var i = 0; i < templates.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            DesignTemplateCard(
              key: templates[i].id == _theme ? _activeCardKey : null,
              template: templates[i],
              locale: locale,
              isActive: templates[i].id == _theme,
              locked: _isThemeLocked(templates[i].id),
              selectingId: _selectingId,
              customizeLoadingSlug: _customizeLoadingSlug,
              onSelect: () => _selectTemplate(templates[i].id),
              onPreview: () => _openPreview(templates[i]),
              onCustomize: () => _openCustomize(templates[i]),
            ),
          ],
      ],
    );
  }

  Widget _buildCustomizeBody(String locale, MenuTemplateInfo template) {
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final showHeroTexts = template.capabilities.heroTexts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: AppColors.pageBackground,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: () => setState(() => _customizingSlug = null),
            borderRadius: BorderRadius.circular(999),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isRtl
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_back_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.t('designBack'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 12,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                s.t('designCustomizePageBadge'),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          s
              .t('designCustomizeTitle')
              .replaceAll('{name}', template.localizedName(locale)),
          textAlign: isRtl ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          showHeroTexts
              ? s.t('designCustomizeDescription')
              : s.t('designCustomizeDescriptionColorsOnly'),
          textAlign: isRtl ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DesignCustomizePanel(
          key: _customizeKey,
          template: template,
          locale: locale,
          menuNameAr: _menuNameAr,
          menuNameEn: _menuNameEn,
          initialPrimary: _primary,
          initialSecondary: _secondary,
          initialHeroTitleAr: _heroTitleAr,
          initialHeroTitleEn: _heroTitleEn,
          initialHeroSubtitleAr: _heroSubtitleAr,
          initialHeroSubtitleEn: _heroSubtitleEn,
          saveLoading: _saving,
          onSave:
              _saving ||
                  (_customizeKey.currentState?.hasInvalidEnglishContent() ??
                      false) ||
                  (_customizeKey.currentState?.hasInvalidColors() ?? false)
              ? null
              : _saveCustomization,
          onFieldChanged: () => setState(() {}),
        ),
      ],
    );
  }

  Widget _buildErrorBody(AppStrings s) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _loadError ?? s.t('retry'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: _load, child: Text(s.t('retry'))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final customizingTemplate = _customizingSlug != null
        ? _templateBySlug(_customizingSlug!)
        : null;
    final isCustomizing =
        customizingTemplate != null && customizingTemplate.canEdit;

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator(strokeWidth: 2));
    } else if (_loadError != null && !isCustomizing) {
      body = _buildErrorBody(s);
    } else if (isCustomizing) {
      body = _buildCustomizeBody(locale, customizingTemplate);
    } else {
      body = _buildBrowseBody(locale);
    }

    return FormScreenScaffold(
      title: s.t('designTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      bodyMaxWidth: isCustomizing ? designCustomizeMaxWidth(context) : null,
      body: body,
    );
  }
}
