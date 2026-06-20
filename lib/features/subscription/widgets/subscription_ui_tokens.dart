import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Mobile subscription spacing rhythm: 4 / 8 / 12 / 16 / 20 / 24
abstract final class SubSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
}

abstract final class SubRadii {
  static const double card = 14;
  static const double chip = 10;
  static const double pill = 999;
  static const double segment = 11;
}

abstract final class SubShadows {
  static List<BoxShadow> card(BuildContext context) => [
        BoxShadow(
          color: AppColors.textPrimary.withValues(alpha: 0.05),
          blurRadius: 10,
          offset: const Offset(0, 3),
          spreadRadius: -2,
        ),
      ];

  static List<BoxShadow> cta(BuildContext context) => [
        BoxShadow(
          color: AppColors.accentPurple.withValues(alpha: 0.28),
          blurRadius: 12,
          offset: const Offset(0, 4),
          spreadRadius: -4,
        ),
      ];
}

TextStyle? subSectionLabel(BuildContext context) {
  return Theme.of(context).textTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: AppColors.textSubtle,
      );
}

TextStyle subPriceValue(BuildContext context) {
  return Theme.of(context).textTheme.headlineMedium!.copyWith(
        fontSize: 28,
        height: 1,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: AppColors.textPrimary,
      );
}

TextStyle subPriceSuffix(BuildContext context) {
  return Theme.of(context).textTheme.bodySmall!.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      );
}
