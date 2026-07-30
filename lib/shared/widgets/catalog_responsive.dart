import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Height of shell bottom navigation bar on phones (excluding safe area).
const double kShellBottomNavHeight = 58;

/// Shell bottom nav height on tablet layouts.
const double kShellBottomNavHeightTablet = 68;

/// Estimated height of compact FAB.
const double kCatalogFabHeight = 44;

/// Extra clearance so last list rows clear the FAB.
const double kCatalogNavClearance = 24;

/// Breakpoints aligned with Material adaptive guidance.
const double kTabletBreakpoint = 600;
const double kExpandedBreakpoint = 900;

enum AppLayoutSize { compact, medium, expanded }

AppLayoutSize appLayoutSizeOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= kExpandedBreakpoint) return AppLayoutSize.expanded;
  if (width >= kTabletBreakpoint) return AppLayoutSize.medium;
  return AppLayoutSize.compact;
}

bool isTabletLayout(BuildContext context) =>
    appLayoutSizeOf(context) != AppLayoutSize.compact;

bool isExpandedLayout(BuildContext context) =>
    appLayoutSizeOf(context) == AppLayoutSize.expanded;

/// Narrow phone width — use denser / stacked layouts.
bool isCompactPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 360;

/// Landscape on any device — phone portrait layouts stay unchanged.
bool isLandscapeLayout(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.landscape;

/// Bottom inset for scrollables / sheets (keyboard + safe area + extra).
double keyboardBottomPadding(BuildContext context, {double extra = 0}) {
  return MediaQuery.viewInsetsOf(context).bottom +
      MediaQuery.paddingOf(context).bottom +
      extra;
}

/// Prefer wrapping over clipping for primary labels (titles, nav, buttons).
Text softLabel(
  String text, {
  TextStyle? style,
  TextAlign? textAlign,
  int maxLines = 3,
}) {
  return Text(
    text,
    style: style,
    textAlign: textAlign,
    softWrap: true,
    maxLines: maxLines,
    overflow: TextOverflow.visible,
  );
}

/// Dialog content max width that fits the current viewport.
double dialogContentMaxWidth(BuildContext context) {
  final screen = MediaQuery.sizeOf(context).width;
  return (screen - 32).clamp(240.0, 440.0);
}

/// Stat grid cell aspect ratio — higher = shorter cells (denser Overview).
double dashboardStatChildAspectRatio(BuildContext context, int crossAxisCount) {
  if (crossAxisCount >= 4 && isLandscapeLayout(context)) return 1.75;
  if (crossAxisCount >= 4) return 2.45;
  // Narrow phones need a slightly taller cell so label text never clips.
  final width = MediaQuery.sizeOf(context).width;
  if (width < 360) return 2.05;
  return 2.35;
}

double contentMaxWidth(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 960,
    AppLayoutSize.medium => 720,
    AppLayoutSize.compact => double.infinity,
  };
}

double formContentMaxWidth(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 640,
    AppLayoutSize.medium => 560,
    AppLayoutSize.compact => double.infinity,
  };
}

/// Wider reading column for design customization (matches web xl content area).
double designCustomizeMaxWidth(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 1040,
    AppLayoutSize.medium => 840,
    AppLayoutSize.compact => double.infinity,
  };
}

/// Fixed preview sidebar width — mirrors web `minmax(0,320px)`.
const double kDesignCustomizePreviewWidth = 320;

/// Minimum controls column before side-by-side is allowed.
const double kDesignCustomizeMinControlsWidth = 520;

/// Gap between preview and controls in side-by-side mode.
const double kDesignCustomizeColumnGap = 24;

/// Side-by-side only when the *available* content width can fit both columns.
bool designCustomizeUseSideBySide(double contentWidth) {
  const minTotal =
      kDesignCustomizePreviewWidth +
      kDesignCustomizeColumnGap +
      kDesignCustomizeMinControlsWidth;
  return contentWidth >= minTotal;
}

/// Centered preview width when stacked on tablet (avoids stretched preview).
double designCustomizeStackedPreviewMaxWidth(BuildContext context) {
  if (!isTabletLayout(context)) return double.infinity;
  return 480;
}

/// Vertical gap between major blocks (controls ↔ preview).
double designCustomizeBlockGap(BuildContext context) {
  return isTabletLayout(context) ? 28 : 24;
}

/// Gap between section cards inside the controls column.
double designCustomizeSectionGap(BuildContext context) {
  return isTabletLayout(context) ? 20 : 16;
}

double responsiveHorizontalPadding(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 32,
    AppLayoutSize.medium => 24,
    AppLayoutSize.compact => AppSpacing.md,
  };
}

double shellBottomNavHeight(BuildContext context) => isTabletLayout(context)
    ? kShellBottomNavHeightTablet
    : kShellBottomNavHeight;

double shellNavIconSize(BuildContext context) =>
    isTabletLayout(context) ? 24 : 20;

double shellNavLabelSize(BuildContext context) {
  if (isTabletLayout(context)) return 11;
  if (isCompactPhone(context)) return 10;
  return 10;
}

int catalogGridCrossAxisCount(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 4,
    AppLayoutSize.medium => 3,
    AppLayoutSize.compact => 2,
  };
}

int catalogListColumnCount(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 2,
    AppLayoutSize.medium => 2,
    AppLayoutSize.compact => 1,
  };
}

int menuListCrossAxisCount(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 3,
    AppLayoutSize.medium => 2,
    AppLayoutSize.compact => 1,
  };
}

int dashboardStatCrossAxisCount(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 4,
    AppLayoutSize.medium => 4,
    AppLayoutSize.compact => 2,
  };
}

int dashboardQuickLinkCrossAxisCount(BuildContext context) {
  return isTabletLayout(context) ? 2 : 1;
}

/// Bottom scroll padding for catalog list content.
double catalogScrollBottomPadding(BuildContext context, {bool hasFab = true}) {
  final safeBottom = MediaQuery.paddingOf(context).bottom;
  var total = kCatalogNavClearance + safeBottom;

  if (hasFab) {
    total += kCatalogFabHeight + AppSpacing.sm;
  }

  return total;
}

EdgeInsets catalogContentPadding(BuildContext context, {bool hasFab = true}) {
  final horizontal = responsiveHorizontalPadding(context);
  return EdgeInsets.fromLTRB(
    horizontal,
    AppSpacing.xs,
    horizontal,
    catalogScrollBottomPadding(context, hasFab: hasFab),
  );
}

EdgeInsets shellTabContentPadding(BuildContext context) {
  return catalogContentPadding(context, hasFab: false);
}

/// Fixed row height when ads render in a responsive multi-column grid.
double adCardGridMainExtent(BuildContext context) {
  return switch (appLayoutSizeOf(context)) {
    AppLayoutSize.expanded => 300,
    AppLayoutSize.medium => 280,
    AppLayoutSize.compact => 260,
  };
}

/// Max image height for ad cards on tablet — avoids 16:9 blow-up in landscape.
double adCardImageMaxHeight(BuildContext context) {
  if (!isTabletLayout(context)) return double.infinity;
  if (isLandscapeLayout(context)) return 200;
  return 240;
}

/// Image section height for a single-column ad card.
double adCardImageHeight(BuildContext context, {double? cardWidth}) {
  final width =
      cardWidth ??
      (MediaQuery.sizeOf(context).width -
          responsiveHorizontalPadding(context) * 2);
  final fromAspect = width * 9 / 16;
  final cap = adCardImageMaxHeight(context);
  if (cap == double.infinity) return fromAspect;
  return fromAspect.clamp(120, cap);
}

/// Builds a responsive column or grid for catalog list cards.
Widget responsiveCatalogList({
  required BuildContext context,
  required int itemCount,
  required Widget Function(BuildContext context, int index) itemBuilder,
  double spacing = AppSpacing.sm,
  double? mainAxisExtent,
}) {
  final columns = catalogListColumnCount(context);
  if (columns <= 1) {
    return Column(
      children: List.generate(itemCount, (index) {
        return Padding(
          padding: EdgeInsets.only(bottom: index < itemCount - 1 ? spacing : 0),
          child: itemBuilder(context, index),
        );
      }),
    );
  }

  return GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
      childAspectRatio: mainAxisExtent == null ? 2.35 : 1,
      mainAxisExtent: mainAxisExtent,
    ),
    itemCount: itemCount,
    itemBuilder: itemBuilder,
  );
}

class CatalogFabLocation extends FloatingActionButtonLocation {
  const CatalogFabLocation({this.margin = 14});

  final double margin;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final fabSize = scaffoldGeometry.floatingActionButtonSize;
    final scaffoldSize = scaffoldGeometry.scaffoldSize;
    final bottomInset = scaffoldGeometry.minInsets.bottom;

    return Offset(
      scaffoldSize.width - fabSize.width - margin,
      scaffoldSize.height - fabSize.height - bottomInset - margin,
    );
  }
}

SliverGridDelegate categoryGridDelegate(BuildContext context) {
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: catalogGridCrossAxisCount(context),
    crossAxisSpacing: AppSpacing.sm,
    mainAxisSpacing: AppSpacing.sm,
    childAspectRatio: 0.72,
  );
}

SliverGridDelegate itemGridDelegate(BuildContext context) {
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: catalogGridCrossAxisCount(context),
    crossAxisSpacing: AppSpacing.sm,
    mainAxisSpacing: AppSpacing.sm,
    childAspectRatio: 0.68,
  );
}
