import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/owner_api_client.dart';
import '../../theme/app_theme.dart';
import 'responsive_content.dart';
import 'catalog_responsive.dart';
import 'locale_toggle.dart';
import 'nested_screen_app_bar.dart';

class OwnerScaffold extends ConsumerWidget {
  const OwnerScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.showBack = false,
    this.onBack,
    this.floatingActionButtonLocation,
    this.fallbackRoute = '/menus',
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBack;
  final VoidCallback? onBack;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final String fallbackRoute;

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallbackRoute);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: !showBack,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || !showBack) return;
          _handleBack(context);
        },
        child: Scaffold(
          backgroundColor: AppColors.pageBackground,
          appBar: showBack
              ? NestedScreenAppBar(
                  title: Text(title),
                  onBack: () => _handleBack(context),
                  fallbackRoute: fallbackRoute,
                  actions: [
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
                      child: LocaleToggle(compact: true),
                    ),
                    ...?actions,
                  ],
                )
              : AppBar(
                  title: Text(title),
                  actions: [
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
                      child: LocaleToggle(compact: true),
                    ),
                    ...?actions,
                  ],
                ),
          body: ResponsiveContent(child: body),
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation:
              floatingActionButtonLocation ?? const CatalogFabLocation(),
        ),
      ),
    );
  }
}
