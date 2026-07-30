import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/owner_api_client.dart';
import '../../theme/app_theme.dart';
import 'catalog_responsive.dart';
import 'responsive_content.dart';
import 'app_button.dart';
import 'ensmenu_brand_ui.dart';
import 'ensmenu_notification.dart';
import 'locale_toggle.dart';
import 'nested_screen_app_bar.dart';

class FormSectionCard extends StatelessWidget {
  const FormSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.035),
            blurRadius: 16,
            offset: const Offset(0, 4),
            spreadRadius: -4,
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 18,
                  color: AppColors.accentPurple.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Segmented active/inactive toggle aligned with web dashboard forms.
class FormStatusSegment extends StatelessWidget {
  const FormStatusSegment({
    super.key,
    required this.value,
    required this.onChanged,
    required this.activeLabel,
    required this.inactiveLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentOption(
              label: activeLabel,
              icon: Icons.check_circle_outline_rounded,
              selected: value,
              selectedColor: AppColors.success,
              onTap: () => onChanged(true),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentOption(
              label: inactiveLabel,
              icon: Icons.pause_circle_outline_rounded,
              selected: !value,
              selectedColor: Colors.amber.shade700,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.background : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      elevation: selected ? 0.5 : 0,
      shadowColor: AppColors.textPrimary.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: selected
                ? Border.all(color: selectedColor.withValues(alpha: 0.25))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? selectedColor : AppColors.textSubtle,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  softWrap: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    height: 1.2,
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

const double kFormSaveBarButtonHeight = 44;
const double kFormSaveBarClearance = 24;

double formScrollBottomPadding(BuildContext context) {
  final safeBottom = MediaQuery.paddingOf(context).bottom;
  return kFormSaveBarButtonHeight +
      AppSpacing.sm * 2 +
      kFormSaveBarClearance +
      safeBottom;
}

class FormStickySaveBar extends StatelessWidget {
  const FormStickySaveBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.98),
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm + bottomInset,
        ),
        child: AppPrimaryButton(
          label: label,
          onPressed: onPressed,
          loading: loading,
        ),
      ),
    );
  }
}

class FormScreenScaffold extends ConsumerWidget {
  const FormScreenScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.saveLabel,
    this.onSave,
    this.saveLoading = false,
    this.actions,
    this.fallbackRoute,
    this.bodyMaxWidth,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final String? saveLabel;
  final VoidCallback? onSave;
  final bool saveLoading;
  final List<Widget>? actions;
  final String? fallbackRoute;
  final double? bodyMaxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final parentReserved =
        EnsmenuNotificationInsets.maybeOf(context)?.bottomReserved ?? 0;
    final saveBarReserved = saveLabel != null
        ? kFormSaveBarButtonHeight + AppSpacing.sm * 2
        : 0.0;

    return EnsmenuNotificationInsets(
      bottomReserved: parentReserved + saveBarReserved,
      child: Directionality(
        textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: PopScope(
          canPop: true,
          child: Scaffold(
            backgroundColor: AppColors.pageBackground,
            resizeToAvoidBottomInset: true,
            appBar: NestedScreenAppBar(
              backgroundColor: AppColors.background,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.2,
                      ),
                    ),
                ],
              ),
              fallbackRoute: fallbackRoute ?? '/menus',
              actions: [
                const Padding(
                  padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
                  child: LocaleToggle(compact: true),
                ),
                ...?actions,
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      responsiveHorizontalPadding(context),
                      AppSpacing.sm,
                      responsiveHorizontalPadding(context),
                      saveLabel != null
                          ? formScrollBottomPadding(context) + keyboardInset
                          : AppSpacing.lg + bottomInset + keyboardInset,
                    ),
                    child: ResponsiveContent(
                      maxWidth: bodyMaxWidth ?? formContentMaxWidth(context),
                      child: body,
                    ),
                  ),
                ),
                if (saveLabel != null)
                  FormStickySaveBar(
                    label: saveLabel!,
                    onPressed: onSave,
                    loading: saveLoading,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GateScreenShell extends ConsumerWidget {
  const GateScreenShell({
    super.key,
    required this.title,
    required this.icon,
    required this.subtitle,
    this.note,
    required this.actions,
  });

  final String title;
  final IconData icon;
  final String subtitle;
  final String? note;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: EnsmenuBrandBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(title),
            actions: const [
              Padding(
                padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: LocaleToggle(),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: EnsmenuAuthCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: AppColors.softPurple,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Icon(
                                  icon,
                                  size: 36,
                                  color: AppColors.accentPurple.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                title,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(fontSize: 18),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                subtitle,
                                style: Theme.of(context).textTheme.bodyLarge,
                                textAlign: TextAlign.center,
                              ),
                              if (note != null && note!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  note!,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
