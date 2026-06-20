import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/catalog_responsive.dart';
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
  final _pageController = PageController(viewportFraction: 0.86);
  final _customizeKey = GlobalKey<DesignCustomizePanelState>();

  String _theme = 'default';
  String? _customizingSlug;
  String? _selectingId;
  String? _customizeLoadingSlug;
  bool _loading = true;
  bool _saving = false;

  String _menuNameAr = '';
  String _menuNameEn = '';
  String _primary = '#7C3AED';
  String _secondary = '#6366F1';
  String _heroTitleAr = '';
  String _heroTitleEn = '';
  String _heroSubtitleAr = '';
  String _heroSubtitleEn = '';

  List<MenuTemplateInfo> get _templates => templatesForMenu(_theme);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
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
    } catch (_) {}
    if (mounted) {
      setState(() => _loading = false);
      _jumpToActiveTemplate();
    }
  }

  void _jumpToActiveTemplate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pageController.hasClients) return;
      final index = _templates.indexWhere((t) => t.id == _theme);
      if (index >= 0) {
        _pageController.jumpToPage(index);
      }
    });
  }

  MenuTemplateInfo? _templateBySlug(String slug) {
    for (final template in kMenuTemplates) {
      if (template.slug == slug) return template;
    }
    return null;
  }

  Future<void> _selectTemplate(String templateId) async {
    setState(() => _selectingId = templateId);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      await ref.read(menusRepositoryProvider).updateMenu(widget.menuId, {
        'theme': templateId,
      });
      setState(() => _theme = templateId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('designTemplateSaved'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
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
    if (!template.canEdit) {
      final locale = ref.read(localeProvider);
      final s = AppStrings(locale);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('designNotEditable'))),
      );
      return;
    }

    setState(() => _customizeLoadingSlug = template.slug);
    try {
      if (template.id != _theme) {
        await _selectTemplate(template.id);
      }
      if (mounted) setState(() => _customizingSlug = template.slug);
    } finally {
      if (mounted) setState(() => _customizeLoadingSlug = null);
    }
  }

  Future<void> _saveCustomization() async {
    if (_customizeKey.currentState == null) return;
    if (_customizeKey.currentState!.hasInvalidEnglishContent()) return;
    if (!_customizeKey.currentState!.validateColors()) return;
    if (_customizeKey.currentState!.hasInvalidColors()) return;

    setState(() => _saving = true);
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      final payload = _customizeKey.currentState!.buildSavePayload();
      await ref
          .read(menuCustomizationRepositoryProvider)
          .update(widget.menuId, payload);
      _primary = payload['primaryColor']?.toString() ?? _primary;
      _secondary = payload['secondaryColor']?.toString() ?? _secondary;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('designCustomizationSaved'))),
        );
        setState(() => _customizingSlug = null);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildCarousel(String locale, {double? maxCardHeight}) {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, child) {
        return PageView.builder(
          controller: _pageController,
          itemCount: _templates.length,
          padEnds: true,
          itemBuilder: (context, index) {
            final template = _templates[index];
            double scale = 1;
            if (_pageController.hasClients) {
              final page = _pageController.page ?? index.toDouble();
              final diff = (page - index).abs();
              scale = 1 - (diff * 0.05).clamp(0, 0.05);
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: DesignTemplateCard(
                template: template,
                locale: locale,
                isActive: template.id == _theme,
                scale: scale,
                maxCardHeight: maxCardHeight,
                selectingId: _selectingId,
                customizeLoadingSlug: _customizeLoadingSlug,
                onSelect: () => _selectTemplate(template.id),
                onPreview: () => _openPreview(template),
                onCustomize: () => _openCustomize(template),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBrowseBody(String locale) {
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final carouselHeight = designCarouselHeight(context);
    final landscape = isLandscapeLayout(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.t('designSubtitle'),
          textAlign: isRtl ? TextAlign.right : TextAlign.left,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.pageBackground.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          ),
          child: Column(
            children: [
              SizedBox(
                height: carouselHeight,
                child: _buildCarousel(
                  locale,
                  maxCardHeight: landscape ? carouselHeight : null,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.t('designSwipeHint'),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSubtle,
                ),
              ),
            ],
          ),
        ),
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
          s.t('designCustomizeTitle').replaceAll(
            '{name}',
            template.localizedName(locale),
          ),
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
          onSave: _saving ||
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

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final customizingTemplate =
        _customizingSlug != null ? _templateBySlug(_customizingSlug!) : null;
    final isCustomizing =
        customizingTemplate != null && customizingTemplate.canEdit;

    return FormScreenScaffold(
      title: s.t('designTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      bodyMaxWidth: isCustomizing ? designCustomizeMaxWidth(context) : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : isCustomizing
              ? _buildCustomizeBody(locale, customizingTemplate)
              : _buildBrowseBody(locale),
    );
  }
}
