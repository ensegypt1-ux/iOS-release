import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/app_theme.dart';

enum EnsmenuLogoSize { compact, hero }

class EnsmenuLogo extends StatelessWidget {
  const EnsmenuLogo({
    super.key,
    this.size = EnsmenuLogoSize.compact,
    this.showIcon = true,
    this.iconOnly = false,
    this.alignment = CrossAxisAlignment.center,
  });

  final EnsmenuLogoSize size;
  final bool showIcon;
  final bool iconOnly;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    if (iconOnly) {
      return EnsmenuBrandIcon(
        size: size == EnsmenuLogoSize.hero ? 72 : 40,
      );
    }

    final iconDimension = size == EnsmenuLogoSize.hero ? 40.0 : 28.0;
    final fontSize = size == EnsmenuLogoSize.hero ? 28.0 : 18.0;
    final gap = size == EnsmenuLogoSize.hero ? AppSpacing.md : AppSpacing.sm;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showIcon) ...[
          EnsmenuBrandIcon(size: iconDimension),
          SizedBox(width: gap),
        ],
        Flexible(
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: alignment,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ENSMENU',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: AppColors.textPrimary,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  height: size == EnsmenuLogoSize.hero ? 3 : 2,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: AppColors.accentPurple.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class EnsmenuBrandIcon extends StatelessWidget {
  const EnsmenuBrandIcon({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.25),
      child: SvgPicture.asset(
        'assets/branding/ensmenu_icon.svg',
        width: size,
        height: size,
        semanticsLabel: 'ENSMENU',
      ),
    );
  }
}
