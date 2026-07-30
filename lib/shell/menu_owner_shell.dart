import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_strings.dart';
import '../core/network/owner_api_client.dart';
import '../shared/widgets/ensmenu_notification.dart';
import '../theme/app_theme.dart';
import '../shared/widgets/catalog_responsive.dart';

enum MenuOwnerTab { home, categories, items, import, more }

/// Fixed, non-parameterized branch root for [tab].
String menuOwnerTabRoot(MenuOwnerTab tab) {
  return switch (tab) {
    MenuOwnerTab.home => '/menus/home',
    MenuOwnerTab.categories => '/menus/categories',
    MenuOwnerTab.items => '/menus/items',
    MenuOwnerTab.import => '/menus/import',
    MenuOwnerTab.more => '/menus/more',
  };
}

/// Menu-scoped location for a bottom-nav tab (`/menus/home/:menuId`, …).
String menuOwnerTabLocation(MenuOwnerTab tab, int menuId) {
  return '${menuOwnerTabRoot(tab)}/$menuId';
}

MenuOwnerTab menuOwnerTabFromPath(String path, int menuId) {
  if (path.startsWith('/menus/categories/') ||
      path.startsWith('/menus/$menuId/categories')) {
    return MenuOwnerTab.categories;
  }
  if (path.startsWith('/menus/items/') ||
      path.startsWith('/menus/$menuId/items')) {
    return MenuOwnerTab.items;
  }
  if (path.startsWith('/menus/import/') ||
      path.startsWith('/menus/$menuId/import')) {
    return MenuOwnerTab.import;
  }
  if (path.startsWith('/menus/more/') ||
      path.startsWith('/menus/$menuId/more')) {
    return MenuOwnerTab.more;
  }
  if (path.startsWith('/menus/home/') ||
      path == '/menus/$menuId' ||
      path.startsWith('/menus/$menuId/')) {
    return MenuOwnerTab.home;
  }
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
  return path.startsWith('/menus/home/') ||
      path.startsWith('/menus/categories/') ||
      path.startsWith('/menus/items/') ||
      path.startsWith('/menus/import/') ||
      path.startsWith('/menus/more/') ||
      path == '/menus/$menuId' ||
      path.startsWith('/menus/$menuId/categories') ||
      path.startsWith('/menus/$menuId/items') ||
      path.startsWith('/menus/$menuId/import') ||
      path.startsWith('/menus/$menuId/more');
}

class MenuOwnerShell extends ConsumerWidget {
  const MenuOwnerShell({
    super.key,
    required this.menuId,
    required this.navigationShell,
  });

  final int menuId;
  final StatefulNavigationShell navigationShell;

  static const _tabOrder = <MenuOwnerTab>[
    MenuOwnerTab.home,
    MenuOwnerTab.categories,
    MenuOwnerTab.items,
    MenuOwnerTab.import,
    MenuOwnerTab.more,
  ];

  void _goTab(BuildContext context, MenuOwnerTab tab) {
    final index = _tabOrder.indexOf(tab);
    if (index < 0) return;
    final location = menuOwnerTabLocation(tab, menuId);
    // goBranch alone would land on the non-parameterized root; always go to the
    // menu-scoped location so :menuId is present. IndexedStack still preserves
    // sibling branch state when switching via matching branch routes.
    if (index != navigationShell.currentIndex) {
      navigationShell.goBranch(index);
    }
    context.go(location);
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

    return EnsmenuNotificationInsets(
      bottomReserved: showNav ? shellBottomNavHeight(context) : 0,
      child: Directionality(
        textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: AppColors.pageBackground,
          body: navigationShell,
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: iconSize,
                color: selected ? AppColors.accentPurple : AppColors.textSubtle,
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: labelSize,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.accentPurple
                      : AppColors.textSubtle,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
