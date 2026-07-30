import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Create action for nested screen app bars (replaces bottom FAB).
class AppBarAddAction extends StatelessWidget {
  const AppBarAddAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Soft outlined style — keeps the page title visually primary.
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final showLabel = width >= 380;
    final iconOnly = width < 340;

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: secondary
          ? BorderSide(color: AppColors.accentPurple.withValues(alpha: 0.28))
          : BorderSide.none,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Semantics(
        button: true,
        label: label,
        child: iconOnly || !showLabel
            ? IconButton(
                onPressed: onPressed,
                tooltip: label,
                style: IconButton.styleFrom(
                  foregroundColor: secondary
                      ? AppColors.accentPurple
                      : Colors.white,
                  backgroundColor: secondary
                      ? AppColors.softPurple
                      : AppColors.accentPurple,
                  minimumSize: const Size(40, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: shape,
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
              )
            : secondary
            ? OutlinedButton.icon(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accentPurple,
                  backgroundColor: AppColors.softPurple.withValues(alpha: 0.55),
                  side: BorderSide(
                    color: AppColors.accentPurple.withValues(alpha: 0.28),
                  ),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  label,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : FilledButton.icon(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accentPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  label,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      ),
    );
  }
}
