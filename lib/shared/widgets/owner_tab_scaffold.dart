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

  void _handleBack(BuildContext context) {
    context.go(fallbackRoute ?? '/menus/$menuId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Directionality(
        textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: AppColors.pageBackground,
          appBar: NestedScreenAppBar(
            title: Text(title),
            onBack: () => _handleBack(context),
            fallbackRoute: fallbackRoute ?? '/menus/$menuId',
            backEnabled: backEnabled,
            bottom: appBarBottom,
            actions: [
              ...?additionalAppBarActions,
              const Padding(
                padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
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
