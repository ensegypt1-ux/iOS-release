import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'catalog_responsive.dart';

/// Compact icon-only add button for catalog screens.
class MobileFloatingAddButton extends StatelessWidget {
  const MobileFloatingAddButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: null,
      onPressed: onPressed,
      tooltip: label,
      elevation: 2,
      highlightElevation: 4,
      backgroundColor: AppColors.accentPurple,
      foregroundColor: Colors.white,
      child: const Icon(Icons.add_rounded, size: 22),
    );
  }
}

class CompactEndFabLocation extends CatalogFabLocation {
  const CompactEndFabLocation() : super(margin: 12);
}

/// Primary create action for nested screen app bars (replaces bottom FAB).
class AppBarAddAction extends StatelessWidget {
  const AppBarAddAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final showLabel = MediaQuery.sizeOf(context).width >= 360;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Semantics(
        button: true,
        label: label,
        child: showLabel
            ? FilledButton.icon(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accentPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : IconButton.filled(
                onPressed: onPressed,
                tooltip: label,
                icon: const Icon(Icons.add_rounded, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.accentPurple,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(40, 40),
                  fixedSize: const Size(40, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
      ),
    );
  }
}
