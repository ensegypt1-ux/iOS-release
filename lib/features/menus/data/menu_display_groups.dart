import '../../../shared/models/menu.dart';

/// Mirrors web `MenuDisplayGroup` in `menuDeliveryGroups.ts`.
sealed class MenuDisplayGroup {
  const MenuDisplayGroup();
}

class StandaloneMenuDisplay extends MenuDisplayGroup {
  const StandaloneMenuDisplay(this.menu);
  final MenuModel menu;
}

class NamedMenuDisplayGroup extends MenuDisplayGroup {
  const NamedMenuDisplayGroup({
    required this.groupId,
    required this.groupName,
    required this.menus,
  });

  final int groupId;
  final String groupName;
  final List<MenuModel> menus;
}

class MenuGroupMeta {
  const MenuGroupMeta({
    required this.inGroup,
    this.groupId,
    this.groupName,
    this.memberCount,
    this.isInbox = false,
  });

  final bool inGroup;
  final int? groupId;
  final String? groupName;
  final int? memberCount;
  final bool isInbox;
}

class MenuGroupSummary {
  const MenuGroupSummary({
    required this.id,
    required this.name,
    required this.menuIds,
  });

  final int id;
  final String name;
  final List<int> menuIds;
}

/// Group menus for dashboard: named clusters + standalone entries.
List<MenuDisplayGroup> buildMenuDisplayGroups(List<MenuModel> menus) {
  if (menus.isEmpty) return const [];

  final processed = <int>{};
  final groups = <MenuDisplayGroup>[];
  final groupMap = <int, ({String name, List<MenuModel> menus})>{};

  for (final menu in menus) {
    final groupId = menu.menuGroupId;
    if (groupId == null || groupId <= 0) continue;

    final name = (menu.menuGroupName?.trim().isNotEmpty == true)
        ? menu.menuGroupName!.trim()
        : '#$groupId';
    final bucket = groupMap[groupId];
    if (bucket != null) {
      bucket.menus.add(menu);
    } else {
      groupMap[groupId] = (name: name, menus: [menu]);
    }
  }

  for (final entry in groupMap.entries) {
    final members = [...entry.value.menus]..sort((a, b) => a.id.compareTo(b.id));
    if (members.length < 2) continue;
    for (final m in members) {
      processed.add(m.id);
    }
    groups.add(
      NamedMenuDisplayGroup(
        groupId: entry.key,
        groupName: entry.value.name,
        menus: members,
      ),
    );
  }

  for (final menu in menus) {
    if (!processed.contains(menu.id)) {
      groups.add(StandaloneMenuDisplay(menu));
      processed.add(menu.id);
    }
  }

  int sortKey(MenuModel m) {
    final parsed = DateTime.tryParse(m.createdAt ?? '');
    if (parsed != null) return parsed.millisecondsSinceEpoch;
    return m.id;
  }

  groups.sort((a, b) {
    final aTime = switch (a) {
      NamedMenuDisplayGroup(:final menus) =>
        menus.map(sortKey).fold<int>(0, (p, e) => e > p ? e : p),
      StandaloneMenuDisplay(:final menu) => sortKey(menu),
    };
    final bTime = switch (b) {
      NamedMenuDisplayGroup(:final menus) =>
        menus.map(sortKey).fold<int>(0, (p, e) => e > p ? e : p),
      StandaloneMenuDisplay(:final menu) => sortKey(menu),
    };
    return bTime.compareTo(aTime);
  });

  return groups;
}

MenuGroupMeta resolveMenuGroupMeta(MenuModel menu) {
  final groupId =
      menu.menuGroupId != null && menu.menuGroupId! > 0
          ? menu.menuGroupId
          : null;
  final memberCount = menu.menuGroupMemberCount ?? 0;

  if (groupId == null || memberCount < 2) {
    return const MenuGroupMeta(inGroup: false);
  }

  return MenuGroupMeta(
    inGroup: true,
    groupId: groupId,
    groupName: menu.menuGroupName,
    memberCount: memberCount,
    isInbox: menu.isGroupInbox,
  );
}

bool isMenuInGroup(MenuModel menu) {
  final groupId = menu.menuGroupId;
  if (groupId == null || groupId <= 0) return false;
  return (menu.menuGroupMemberCount ?? 0) >= 2;
}

/// Menus available when creating a new group.
List<MenuModel> menusAvailableForGroup(List<MenuModel> menus) {
  return menus.where((m) => !isMenuInGroup(m)).toList();
}

List<MenuGroupSummary> extractMenuGroupsFromMenus(List<MenuModel> menus) {
  final map = <int, MenuGroupSummary>{};

  for (final menu in menus) {
    if (!isMenuInGroup(menu) || menu.menuGroupId == null) continue;

    final groupId = menu.menuGroupId!;
    final existing = map[groupId];
    if (existing != null) {
      if (!existing.menuIds.contains(menu.id)) {
        map[groupId] = MenuGroupSummary(
          id: existing.id,
          name: existing.name,
          menuIds: [...existing.menuIds, menu.id],
        );
      }
    } else {
      map[groupId] = MenuGroupSummary(
        id: groupId,
        name: (menu.menuGroupName?.trim().isNotEmpty == true)
            ? menu.menuGroupName!.trim()
            : '#$groupId',
        menuIds: [menu.id],
      );
    }
  }

  return map.values
      .map(
        (g) => MenuGroupSummary(
          id: g.id,
          name: g.name,
          menuIds: [...g.menuIds]..sort(),
        ),
      )
      .toList();
}

/// Standalone menus that can join an existing group.
List<MenuModel> menusAvailableToJoinGroup(List<MenuModel> menus) {
  return menus.where((m) => !isMenuInGroup(m)).toList();
}
