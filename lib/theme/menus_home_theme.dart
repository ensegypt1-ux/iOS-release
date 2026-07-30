import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Visual tokens for the Owner home (Menus) surface.
///
/// The home screen composes a hero, two section cards and the menu cards. Each
/// of those used to pick its own radius and shadow, which is what made the page
/// read as unrelated boxes; sharing one scale is what holds it together.
abstract final class MenusHomeRadii {
  static const double hero = 22;
  static const double card = 18;
  static const double thumb = 14;
  static const double control = 12;
  static const double inset = 12;
  static const double pill = 999;
}

abstract final class MenusHomeShadows {
  /// Two-stop shadow: a wide soft lift plus a tight contact edge, so cards read
  /// as raised without the grey halo a single large blur leaves behind.
  static List<BoxShadow> get card => [
    BoxShadow(
      color: AppColors.textPrimary.withValues(alpha: 0.05),
      blurRadius: 18,
      offset: const Offset(0, 8),
      spreadRadius: -10,
    ),
    BoxShadow(
      color: AppColors.textPrimary.withValues(alpha: 0.03),
      blurRadius: 3,
      offset: const Offset(0, 1),
      spreadRadius: -1,
    ),
  ];

  static List<BoxShadow> get hero => [
    BoxShadow(
      color: AppColors.primaryDark.withValues(alpha: 0.26),
      blurRadius: 26,
      offset: const Offset(0, 14),
      spreadRadius: -14,
    ),
  ];

  static List<BoxShadow> get primaryButton => [
    BoxShadow(
      color: AppColors.primaryDark.withValues(alpha: 0.24),
      blurRadius: 12,
      offset: const Offset(0, 5),
      spreadRadius: -6,
    ),
  ];
}

abstract final class MenusHomeGradients {
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.royalPurple,
      AppColors.deepIndigo,
      AppColors.primaryDark,
    ],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient action = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.accentPurple, AppColors.primaryDark],
  );
}

/// Surface used by every non-hero card on the home screen.
BoxDecoration menusHomeCard({Color? borderColor}) {
  return BoxDecoration(
    color: AppColors.background,
    borderRadius: BorderRadius.circular(MenusHomeRadii.card),
    border: Border.all(
      color: borderColor ?? AppColors.border.withValues(alpha: 0.9),
    ),
    boxShadow: MenusHomeShadows.card,
  );
}

/// Overline used above every section on the home screen.
TextStyle? menusSectionLabel(BuildContext context) {
  return Theme.of(context).textTheme.labelSmall?.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: AppColors.textSubtle,
  );
}

/// "Forward" glyphs have to flip with the text direction, otherwise Arabic
/// points a chevron back at the content it is leaving.
///
/// Material's chevron icons set `matchTextDirection`, so picking
/// [Icons.chevron_left_rounded] under RTL would be mirrored again and end up
/// pointing right. Lock [textDirection] to LTR when painting the icon.
IconData menusForwardChevron(BuildContext context) {
  return Directionality.of(context) == TextDirection.rtl
      ? Icons.chevron_left_rounded
      : Icons.chevron_right_rounded;
}

IconData menusForwardArrow(BuildContext context) {
  return Directionality.of(context) == TextDirection.rtl
      ? Icons.arrow_back_rounded
      : Icons.arrow_forward_rounded;
}

/// Paints [menusForwardChevron] without the Material auto-mirror.
Widget menusForwardChevronIcon(
  BuildContext context, {
  double size = 20,
  Color? color,
}) {
  return Icon(
    menusForwardChevron(context),
    size: size,
    color: color,
    textDirection: TextDirection.ltr,
  );
}

/// Paints [menusForwardArrow] without the Material auto-mirror.
Widget menusForwardArrowIcon(
  BuildContext context, {
  double size = 18,
  Color? color,
}) {
  return Icon(
    menusForwardArrow(context),
    size: size,
    color: color,
    textDirection: TextDirection.ltr,
  );
}
