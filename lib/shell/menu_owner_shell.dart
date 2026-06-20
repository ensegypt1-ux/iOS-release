import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_strings.dart';
import '../core/network/owner_api_client.dart';
import '../theme/app_theme.dart';
import '../shared/widgets/catalog_responsive.dart';

enum MenuOwnerTab { home, categories, items, import, more }

MenuOwnerTab menuOwnerTabFromPath(String path, int menuId) {
  final base = '/menus/$menuId';
  if (path.startsWith('$base/categories')) return MenuOwnerTab.categories;
  if (path.startsWith('$base/items')) return MenuOwnerTab.items;
  if (path.startsWith('$base/import')) return MenuOwnerTab.import;
  if (path.startsWith('$base/more')) return MenuOwnerTab.more;
  if (path == base || path.startsWith('$base/')) return MenuOwnerTab.home;
  return MenuOwnerTab.home;
}

bool menuOwnerShellShowsBottomNav(String path, int menuId) {
  if (path.contains('/new') ||
      path.contains('/edit') ||
      path.contains('/settings') ||
      path.contains('/analytics') ||
      path.contains('/share') ||
      path.contains('/activity') ||
      path.contains('/advertisements') ||
      path.contains('/subscription') ||
      path.contains('/payment-history') ||
      path.endsWith('/create')) {
    return false;
  }
  final base = '/menus/$menuId';
  return path == base ||
      path.startsWith('$base/categories') ||
      path.startsWith('$base/items') ||
      path.startsWith('$base/import') ||
      path.startsWith('$base/more');
}

class MenuOwnerShell extends ConsumerWidget {
  const MenuOwnerShell({
    super.key,
    required this.menuId,
    required this.child,
  });

  final int menuId;
  final Widget child;

  void _goTab(BuildContext context, MenuOwnerTab tab) {
    final path = switch (tab) {
      MenuOwnerTab.home => '/menus/$menuId',
      MenuOwnerTab.categories => '/menus/$menuId/categories',
      MenuOwnerTab.items => '/menus/$menuId/items',
      MenuOwnerTab.import => '/menus/$menuId/import',
      MenuOwnerTab.more => '/menus/$menuId/more',
    };
    context.go(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final path = GoRouterState.of(context).uri.path;
    final showNav = menuOwnerShellShowsBottomNav(path, menuId);
    final current = menuOwnerTabFromPath(path, menuId);
    final navHeight = shellBottomNavHeight(context);
    final iconSize = shellNavIconSize(context);
    final labelSize = shellNavLabelSize(context);

    final items = [
      _NavItem(
        tab: MenuOwnerTab.home,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: s.t('navHome'),
      ),
      _NavItem(
        tab: MenuOwnerTab.categories,
        icon: Icons.category_outlined,
        selectedIcon: Icons.category_rounded,
        label: s.t('navCategories'),
      ),
      _NavItem(
        tab: MenuOwnerTab.items,
        icon: Icons.restaurant_menu_outlined,
        selectedIcon: Icons.restaurant_menu_rounded,
        label: s.t('navItems'),
      ),
      _NavItem(
        tab: MenuOwnerTab.import,
        icon: Icons.auto_fix_high_outlined,
        selectedIcon: Icons.auto_fix_high_rounded,
        label: s.t('navImport'),
      ),
      _NavItem(
        tab: MenuOwnerTab.more,
        icon: Icons.more_horiz_rounded,
        selectedIcon: Icons.more_horiz_rounded,
        label: s.t('navMore'),
      ),
    ];

    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: child,
        bottomNavigationBar: showNav
            ? Material(
                color: AppColors.background,
                elevation: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      height: navHeight,
                      child: Row(
                        children: items.map((item) {
                          final selected = current == item.tab;
                          return Expanded(
                            child: _ShellNavButton(
                              item: item,
                              selected: selected,
                              iconSize: iconSize,
                              labelSize: labelSize,
                              onTap: () => _goTab(context, item.tab),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.tab,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final MenuOwnerTab tab;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _ShellNavButton extends StatelessWidget {
  const _ShellNavButton({
    required this.item,
    required this.selected,
    required this.iconSize,
    required this.labelSize,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final double iconSize;
  final double labelSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.accentPurple.withValues(alpha: 0.06),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.selectedIcon : item.icon,
              size: iconSize,
              color: selected ? AppColors.accentPurple : AppColors.textSubtle,
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: TextStyle(
                fontSize: labelSize,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.accentPurple : AppColors.textSubtle,
                height: 1.1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
