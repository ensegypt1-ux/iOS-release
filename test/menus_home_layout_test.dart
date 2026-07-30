import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:ens_owner_app/core/l10n/app_strings.dart';
import 'package:ens_owner_app/features/menus/widgets/menu_group_section.dart';
import 'package:ens_owner_app/features/menus/widgets/menus_plan_status_banner.dart';
import 'package:ens_owner_app/shared/models/auth_user.dart';
import 'package:ens_owner_app/shared/models/menu.dart';
import 'package:ens_owner_app/shared/widgets/owner_menu_card.dart';

/// Layout guards for the Owner home surfaces. Every card there is built from
/// rows of variable-length labels, so the cheap regression to catch is an
/// overflow on a narrow phone or at a large text scale.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The cards format created/updated dates per locale.
  initializeDateFormatting();

  Future<void> pumpSurface(
    WidgetTester tester, {
    required Size size,
    required double textScale,
    required TextDirection direction,
    required Widget child,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: SingleChildScrollView(
                child: Padding(padding: const EdgeInsets.all(12), child: child),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  MenuModel menuFixture({
    required int id,
    bool isActive = true,
    bool withDescription = true,
  }) {
    return MenuModel(
      id: id,
      slug: 'downtown-branch-$id',
      nameEn: 'Downtown branch — dinner and late night menu',
      nameAr: 'قائمة العشاء والوجبات المتأخرة لفرع وسط البلد',
      descriptionEn: withDescription
          ? 'Seasonal plates, desserts and a short drinks list for the evening service.'
          : null,
      descriptionAr: withDescription
          ? 'أطباق موسمية وحلويات وقائمة مشروبات قصيرة لخدمة المساء.'
          : null,
      isActive: isActive,
      createdAt: '2026-01-12T10:00:00.000Z',
      updatedAt: '2026-02-03T18:30:00.000Z',
    );
  }

  Widget menuCard(MenuModel menu, String locale) {
    final s = AppStrings(locale);
    return OwnerMenuCard(
      menu: menu,
      locale: locale,
      activeLabel: s.t('active'),
      pausedLabel: s.t('paused'),
      manageLabel: s.t('manageMenu'),
      previewLabel: s.t('preview'),
      createdAtLabel: s.t('createdAt'),
      updatedAtLabel: s.t('updatedAt'),
      isToggling: false,
      isBusy: false,
      onManage: () {},
      onPreview: () {},
      onToggle: () {},
      onDelete: () {},
      onCopy: () {},
      inboxBadgeLabel: s.t('menuGroupInboxBadge'),
      addToGroupLabel: s.t('menuGroupAddToGroup'),
      onAddToGroup: () {},
    );
  }

  const sizes = <Size>[Size(320, 640), Size(360, 780), Size(430, 932)];

  group('OwnerMenuCard', () {
    for (final size in sizes) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          'active card fits ${size.width.toInt()}px at textScale $scale',
          (tester) async {
            await pumpSurface(
              tester,
              size: size,
              textScale: scale,
              direction: TextDirection.ltr,
              child: menuCard(menuFixture(id: 1), 'en'),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('paused card in Arabic lays out right to left', (tester) async {
      await pumpSurface(
        tester,
        size: const Size(320, 640),
        textScale: 1.3,
        direction: TextDirection.rtl,
        child: menuCard(menuFixture(id: 2, isActive: false), 'ar'),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(OwnerMenuCard), findsOneWidget);
    });

    testWidgets('card without a description still renders its footer', (
      tester,
    ) async {
      await pumpSurface(
        tester,
        size: const Size(360, 780),
        textScale: 1,
        direction: TextDirection.ltr,
        child: menuCard(menuFixture(id: 3, withDescription: false), 'en'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings('en').t('manageMenu')), findsOneWidget);
    });
  });

  group('MenusPlanStatusBanner', () {
    const proPlan = SubscriptionInfo(
      planId: 2,
      planName: 'Pro',
      billingCycle: 'monthly',
      maxMenus: 5,
      maxProductsPerMenu: 500,
    );

    testWidgets('free plan shows the upgrade action', (tester) async {
      await pumpSurface(
        tester,
        size: const Size(320, 640),
        textScale: 1.3,
        direction: TextDirection.ltr,
        child: MenusPlanStatusBanner(
          subscription: null,
          menuCount: 1,
          maxMenus: 1,
          s: AppStrings('en'),
          onUpgrade: () {},
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings('en').t('upgradePlan')), findsOneWidget);
    });

    testWidgets('pro plan hero fits a narrow Arabic viewport', (tester) async {
      await pumpSurface(
        tester,
        size: const Size(320, 640),
        textScale: 1.3,
        direction: TextDirection.rtl,
        child: MenusPlanStatusBanner(
          subscription: proPlan,
          menuCount: 3,
          maxMenus: 5,
          s: AppStrings('ar'),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('MenuGroupSection', () {
    testWidgets('header and members fit a narrow viewport', (tester) async {
      await pumpSurface(
        tester,
        size: const Size(320, 640),
        textScale: 1.3,
        direction: TextDirection.ltr,
        child: MenuGroupSection(
          groupName: 'Downtown cluster',
          memberCountLabel: '2 menus',
          manageLabel: AppStrings('en').t('menuGroupManage'),
          onManage: () {},
          children: [
            menuCard(menuFixture(id: 4), 'en'),
            menuCard(menuFixture(id: 5, isActive: false), 'en'),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
