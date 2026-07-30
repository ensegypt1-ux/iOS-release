import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';

class NestedScreenAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const NestedScreenAppBar({
    super.key,
    required this.title,
    this.actions,
    this.backgroundColor,
    this.centerTitle,
    this.onBack,
    this.backEnabled = true,
    this.fallbackRoute = '/menus',
    this.bottom,
  });

  final Widget title;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final bool? centerTitle;
  final VoidCallback? onBack;
  final bool backEnabled;
  final String fallbackRoute;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize {
    final bottomHeight = bottom?.preferredSize.height ?? 0;
    return Size.fromHeight(kToolbarHeight + bottomHeight);
  }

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
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor ?? AppColors.background,
      centerTitle: centerTitle,
      leading: backEnabled
          ? BackButton(onPressed: () => _handleBack(context))
          : null,
      automaticallyImplyLeading: backEnabled,
      leadingWidth: 48,
      title: title,
      actions: actions,
      bottom: bottom,
    );
  }
}
