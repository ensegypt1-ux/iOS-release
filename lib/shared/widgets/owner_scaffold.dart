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
    this.showTitle = true,
    this.onBack,
    this.floatingActionButtonLocation,
    this.fallbackRoute = '/menus',
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBack;

  /// When false, the app bar keeps [title] for semantics but does not paint it.
  /// Useful on home surfaces that already identify the page in the body.
  final bool showTitle;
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
    final localeToggle = const Padding(
      padding: EdgeInsetsDirectional.only(start: AppSpacing.xs),
      child: LocaleToggle(compact: true),
    );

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
                  title: showTitle ? Text(title) : const SizedBox.shrink(),
                  onBack: () => _handleBack(context),
                  fallbackRoute: fallbackRoute,
                  actions: [
                    localeToggle,
                    ...?actions,
                  ],
                )
              : AppBar(
                  // Pin the language toggle to the start edge (right in Arabic,
                  // left in English) instead of packing it into the trailing
                  // action cluster with create / bell / logout.
                  leading: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: localeToggle,
                    ),
                  ),
                  leadingWidth: 96,
                  title: showTitle ? Text(title) : null,
                  titleSpacing: showTitle ? null : 0,
                  actions: [...?actions],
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
