import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_templates.dart';
import 'design_template_preview.dart';

/// Full-width template card for the vertical Design list.
///
/// Sizes to content (preview aspect ratio + footer). No fixed outer height.
class DesignTemplateCard extends StatelessWidget {
  const DesignTemplateCard({
    super.key,
    required this.template,
    required this.locale,
    required this.isActive,
    required this.selectingId,
    required this.customizeLoadingSlug,
    required this.onSelect,
    required this.onPreview,
    required this.onCustomize,
    this.locked = false,
  });

  final MenuTemplateInfo template;
  final String locale;
  final bool isActive;
  final bool locked;
  final String? selectingId;
  final String? customizeLoadingSlug;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onCustomize;

  bool get _isRtl => locale == 'ar';

  /// Caps preview height so wide/tall screens stay scannable.
  /// Uses screen height only (ignores text scale).
  static double maxPreviewHeight(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    return (screenH * 0.42).clamp(240.0, 420.0);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);
    final isSelecting = selectingId == template.id;
    final isCustomizeLoading = customizeLoadingSlug == template.slug;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.5)
              : AppColors.border,
          width: isActive ? 1.5 : 1,
        ),
        boxShadow: [
          if (isActive)
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 8),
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
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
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
                  ),
                ),
                _CardFooter(
                  template: template,
                  locale: locale,
                  isRtl: _isRtl,
                  isActive: isActive,
                  locked: locked,
                  isSelecting: isSelecting,
                  isCustomizeLoading: isCustomizeLoading,
                  onSelect: onSelect,
                  onPreview: onPreview,
                  onCustomize: onCustomize,
                ),
              ],
            ),
            if (isActive)
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 4,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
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
  });

  final MenuTemplateInfo template;
  final String locale;
  final bool isActive;
  final bool isRtl;
  final String activeNowLabel;
  final String currentTemplateLabel;
  final String underConstructionLabel;
  final String newBadgeLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final maxH = DesignTemplateCard.maxPreviewHeight(context);
        final aspect = DesignTemplatePreview.previewAspectRatio;

        var width = maxW;
        var height = width / aspect;
        if (height > maxH) {
          height = maxH;
          width = height * aspect;
        }

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DesignTemplatePreview(
                    template: template,
                    fit: BoxFit.contain,
                    animate: false,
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
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: isRtl
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: _Badge(
                                label: activeNowLabel,
                                background: const Color(0xFF10B981),
                                foreground: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: isRtl
                                  ? Alignment.centerLeft
                                  : Alignment.centerRight,
                              child: _Badge(
                                label: currentTemplateLabel,
                                background: const Color(0xFFECFDF5),
                                foreground: const Color(0xFF047857),
                                border: const Color(0xFFA7F3D0),
                              ),
                            ),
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
              ),
            ),
          ),
        );
      },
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
    this.locked = false,
  });

  final MenuTemplateInfo template;
  final String locale;
  final bool isRtl;
  final bool isActive;
  final bool locked;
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.localizedName(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: isRtl ? TextAlign.right : TextAlign.left,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      template.id == 'default'
                          ? s.t('designDefaultHelper')
                          : s.t('designTemplateHelper'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: isRtl ? TextAlign.right : TextAlign.left,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        color: AppColors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (locked)
                const _Badge(
                  label: 'PRO',
                  background: Color(0xFFFEF3C7),
                  foreground: Color(0xFFB45309),
                  border: Color(0xFFFDE68A),
                )
              else if (isActive)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: Color(0xFF10B981),
                )
              else if (template.id == 'default')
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
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _PrimaryActionButton(
            label: locked
                ? s.t('proUpgradeTitle')
                : isActive
                    ? s.t('designActiveButton')
                    : s.t('designUseTemplate'),
            isActive: isActive && !locked,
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
              if (template.canEdit && !locked) ...[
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
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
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
                    Icon(icon, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String templatePreviewUrl(MenuTemplateInfo template) {
  return PublicMenuUrls.forMenu(slug: template.slug).linkUrl;
}
