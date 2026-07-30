import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/owner_api_client.dart';
import '../../theme/app_theme.dart';
import 'responsive_content.dart';
import 'catalog_responsive.dart';
import 'locale_toggle.dart';
import 'nested_screen_app_bar.dart';

/// Standard scaffold for menu tab screens (categories, items, etc.).
class OwnerTabScaffold extends ConsumerWidget {
  const OwnerTabScaffold({
    super.key,
    required this.menuId,
    required this.title,
    required this.body,
    this.floatingActionButton,
    this.onRefresh,
    this.fallbackRoute,
    this.appBarBottom,
    this.backEnabled = true,
    this.additionalAppBarActions,
    this.onConfirmLeave,
  });

  final int menuId;
  final String title;
  final Widget body;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final String? fallbackRoute;
  final PreferredSizeWidget? appBarBottom;
  final bool backEnabled;
  final List<Widget>? additionalAppBarActions;

  /// When set, invoked before navigating away. Return `true` to leave.
  final Future<bool> Function()? onConfirmLeave;

  Future<void> _handleBack(BuildContext context) async {
    if (onConfirmLeave != null) {
      final allow = await onConfirmLeave!();
      if (!allow) return;
    }
    if (!context.mounted) return;
    context.go(fallbackRoute ?? '/menus/$menuId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleBack(context);
      },
      child: Directionality(
        textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: AppColors.pageBackground,
          appBar: NestedScreenAppBar(
            title: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
            onBack: () => _handleBack(context),
            fallbackRoute: fallbackRoute ?? '/menus/$menuId',
            backEnabled: backEnabled,
            bottom: appBarBottom,
            actions: [
              ...?additionalAppBarActions,
              const Padding(
                padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: LocaleToggle(compact: true),
              ),
            ],
          ),
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation: const CatalogFabLocation(),
          body: ResponsiveContent(
            child: onRefresh != null
                ? RefreshIndicator(
                    color: AppColors.accentPurple,
                    onRefresh: onRefresh!,
                    child: body,
                  )
                : body,
          ),
        ),
      ),
    );
  }
}
