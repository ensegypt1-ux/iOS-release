import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_templates.dart';
import 'design_template_preview.dart';

class DesignTemplateCard extends StatelessWidget {
  const DesignTemplateCard({
    super.key,
    required this.template,
    required this.locale,
    required this.isActive,
    required this.scale,
    required this.selectingId,
    required this.customizeLoadingSlug,
    required this.onSelect,
    required this.onPreview,
    required this.onCustomize,
    this.maxCardHeight,
  });

  final MenuTemplateInfo template;
  final String locale;
  final bool isActive;
  final double scale;
  final double? maxCardHeight;
  final String? selectingId;
  final String? customizeLoadingSlug;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onCustomize;

  bool get _isRtl => locale == 'ar';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);
    final isSelecting = selectingId == template.id;
    final isCustomizeLoading = customizeLoadingSlug == template.slug;

    final cardBody = maxCardHeight != null
        ? SizedBox(
            height: maxCardHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: _PreviewFrame(
                      template: template,
                      locale: locale,
                      isActive: isActive,
                      isRtl: _isRtl,
                      activeNowLabel: s.t('designActiveNow'),
                      currentTemplateLabel: s.t('designCurrentTemplate'),
                      underConstructionLabel: s.t('designUnderConstruction'),
                      newBadgeLabel: s.t('designNewBadge'),
                      fillHeight: true,
                    ),
                  ),
                ),
                _CardFooter(
                  template: template,
                  locale: locale,
                  isRtl: _isRtl,
                  isActive: isActive,
                  isSelecting: isSelecting,
                  isCustomizeLoading: isCustomizeLoading,
                  onSelect: onSelect,
                  onPreview: onPreview,
                  onCustomize: onCustomize,
                ),
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: _PreviewFrame(
                    template: template,
                    locale: locale,
                    isActive: isActive,
                    isRtl: _isRtl,
                    activeNowLabel: s.t('designActiveNow'),
                    currentTemplateLabel: s.t('designCurrentTemplate'),
                    underConstructionLabel: s.t('designUnderConstruction'),
                    newBadgeLabel: s.t('designNewBadge'),
                  ),
                ),
              ),
              _CardFooter(
                template: template,
                locale: locale,
                isRtl: _isRtl,
                isActive: isActive,
                isSelecting: isSelecting,
                isCustomizeLoading: isCustomizeLoading,
                onSelect: onSelect,
                onPreview: onPreview,
                onCustomize: onCustomize,
              ),
            ],
          );

    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.45)
                : AppColors.border,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: [
            if (isActive)
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              )
            else
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: cardBody,
        ),
      ),
    );
  }
}

class _PreviewFrame extends StatelessWidget {
  const _PreviewFrame({
    required this.template,
    required this.locale,
    required this.isActive,
    required this.isRtl,
    required this.activeNowLabel,
    required this.currentTemplateLabel,
    required this.underConstructionLabel,
    required this.newBadgeLabel,
    this.fillHeight = false,
  });

  final MenuTemplateInfo template;
  final String locale;
  final bool isActive;
  final bool isRtl;
  final String activeNowLabel;
  final String currentTemplateLabel;
  final String underConstructionLabel;
  final String newBadgeLabel;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final previewHeight =
              fillHeight ? constraints.maxHeight : constraints.maxWidth * 0.75;
          return Stack(
            fit: StackFit.expand,
            children: [
              DesignTemplatePreview(
                template: template,
                height: previewHeight,
              ),
              if (isActive)
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: Row(
                    textDirection:
                        isRtl ? TextDirection.rtl : TextDirection.ltr,
                    children: [
                      _Badge(
                        label: activeNowLabel,
                        background: const Color(0xFF10B981),
                        foreground: Colors.white,
                      ),
                      const Spacer(),
                      _Badge(
                        label: currentTemplateLabel,
                        background: const Color(0xFFECFDF5),
                        foreground: const Color(0xFF047857),
                        border: const Color(0xFFA7F3D0),
                      ),
                    ],
                  ),
                ),
              if (template.isUnderConstruction)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _Badge(
                      label: underConstructionLabel,
                      background: const Color(0xFF475569),
                      foreground: Colors.white,
                    ),
                  ),
                )
              else if (template.isNew && !isActive)
                Positioned(
                  top: 10,
                  right: isRtl ? null : 10,
                  left: isRtl ? 10 : null,
                  child: _Badge(
                    label: newBadgeLabel,
                    background: const Color(0xFFFEF3C7),
                    foreground: const Color(0xFFB45309),
                    border: const Color(0xFFFDE68A),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CardFooter extends StatelessWidget {
  const _CardFooter({
    required this.template,
    required this.locale,
    required this.isRtl,
    required this.isActive,
    required this.isSelecting,
    required this.isCustomizeLoading,
    required this.onSelect,
    required this.onPreview,
    required this.onCustomize,
  });

  final MenuTemplateInfo template;
  final String locale;
  final bool isRtl;
  final bool isActive;
  final bool isSelecting;
  final bool isCustomizeLoading;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.localizedName(locale),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      template.id == 'default'
                          ? s.t('designDefaultHelper')
                          : s.t('designTemplateHelper'),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              if (template.id == 'default')
                _Badge(
                  label: s.t('designDefaultBadge'),
                  background: AppColors.primary.withValues(alpha: 0.1),
                  foreground: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            template.localizedDescription(locale),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: isRtl ? TextAlign.right : TextAlign.left,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          _PrimaryActionButton(
            label: isActive
                ? s.t('designActiveButton')
                : s.t('designUseTemplate'),
            isActive: isActive,
            loading: isSelecting,
            onPressed: isSelecting ? null : onSelect,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SecondaryActionButton(
                  icon: Icons.visibility_outlined,
                  label: s.t('preview'),
                  onPressed: onPreview,
                ),
              ),
              if (template.canEdit) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _SecondaryActionButton(
                    icon: Icons.tune_rounded,
                    label: s.t('designCustomize'),
                    loading: isCustomizeLoading,
                    onPressed: isCustomizeLoading ? null : onCustomize,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
    this.border,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: border != null ? Border.all(color: border!) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.label,
    required this.isActive,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool isActive;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bg = isActive ? const Color(0xFF10B981) : AppColors.primary;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryActionButton extends StatelessWidget {
  const _SecondaryActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String templatePreviewUrl(MenuTemplateInfo template) {
  return buildPublicMenuLinkUrl(template.slug);
}
