import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/menus_home_theme.dart';

/// Visual section wrapper for a named menu group on the menus list.
class MenuGroupSection extends StatelessWidget {
  const MenuGroupSection({
    super.key,
    required this.groupName,
    required this.memberCountLabel,
    required this.manageLabel,
    required this.onManage,
    required this.children,
  });

  final String groupName;
  final String memberCountLabel;
  final String manageLabel;
  final VoidCallback? onManage;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: menusHomeCard(
        borderColor: AppColors.accentPurple.withValues(alpha: 0.18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tinted rather than filled: the dark gradient belongs to the page
          // hero, and repeating it per group made the list feel heavy.
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
            decoration: BoxDecoration(
              color: AppColors.softPurple,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.accentPurple.withValues(alpha: 0.14),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(MenusHomeRadii.control),
                    border: Border.all(
                      color: AppColors.accentPurple.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Icon(
                    Icons.hub_rounded,
                    color: AppColors.accentPurple,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        memberCountLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onManage != null) ...[
                  const SizedBox(width: 8),
                  _GroupManageButton(label: manageLabel, onTap: onManage!),
                ],
              ],
            ),
          ),
          // Tinted well behind the member cards so they still read as cards
          // instead of white panels on a white parent.
          Container(
            color: AppColors.pageBackground,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupManageButton extends StatelessWidget {
  const _GroupManageButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MenusHomeRadii.pill);

    return Material(
      color: AppColors.background,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: AppColors.accentPurple.withValues(alpha: 0.12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: AppColors.accentPurple.withValues(alpha: 0.26),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.tune_rounded,
                  size: 14,
                  color: AppColors.accentPurple,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.accentPurple,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
