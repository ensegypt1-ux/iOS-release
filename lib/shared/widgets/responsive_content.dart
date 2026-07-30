import 'package:flutter/material.dart';

import 'catalog_responsive.dart';

/// Centers page content and constrains width on tablet / desktop-class layouts.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double? maxWidth;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final resolvedMaxWidth = maxWidth ?? contentMaxWidth(context);

    if (resolvedMaxWidth == double.infinity) {
      return child;
    }

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: resolvedMaxWidth),
        child: child,
      ),
    );
  }
}

/// Two-column dashboard layout for tablet landscape.
class ResponsiveDashboardColumns extends StatelessWidget {
  const ResponsiveDashboardColumns({
    super.key,
    required this.primary,
    required this.secondary,
    this.columnGap = 20,
  });

  final Widget primary;
  final Widget secondary;
  final double columnGap;

  @override
  Widget build(BuildContext context) {
    final useSideBySide =
        isExpandedLayout(context) &&
        MediaQuery.orientationOf(context) == Orientation.landscape;

    if (!useSideBySide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primary,
          SizedBox(height: columnGap),
          secondary,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: primary),
        SizedBox(width: columnGap),
        Expanded(flex: 2, child: secondary),
      ],
    );
  }
}
