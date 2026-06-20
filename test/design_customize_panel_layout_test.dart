import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/features/menus/data/menu_templates.dart';
import 'package:ens_owner_app/features/menus/widgets/design_customize_panel.dart';

MenuTemplateInfo get _editableTemplate => kMenuTemplates.firstWhere(
      (t) => t.canEdit,
    );

Future<void> _pumpPanel(
  WidgetTester tester, {
  required Size size,
  required double contentWidth,
}) async {
  final view = tester.view;
  view.physicalSize = size;
  view.devicePixelRatio = 1.0;
  addTearDown(view.resetPhysicalSize);
  addTearDown(view.resetDevicePixelRatio);

  await tester.binding.setSurfaceSize(Size(size.width, size.height * 2.5));

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              key: const Key('design_customize_screenshot'),
              child: SizedBox(
                width: contentWidth,
                child: DesignCustomizePanel(
                  template: _editableTemplate,
                  locale: 'ar',
                  menuNameAr: 'قائمة تجريبية',
                  menuNameEn: 'Demo Menu',
                  initialPrimary: '#22c55e',
                  initialSecondary: '#0ea5e9',
                  initialHeroTitleAr: '',
                  initialHeroTitleEn: '',
                  initialHeroSubtitleAr: '',
                  initialHeroSubtitleEn: '',
                  onSave: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('DesignCustomizePanel layout', () {
    testWidgets('mobile portrait — stacks without overflow', (tester) async {
      await _pumpPanel(
        tester,
        size: const Size(390, 844),
        contentWidth: 358,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('design_customize_layout')), findsOneWidget);
      await expectLater(
        find.byKey(const Key('design_customize_screenshot')),
        matchesGoldenFile('goldens/design_customize_mobile_portrait.png'),
      );
    });

    testWidgets('tablet portrait — centered cards without overflow', (
      tester,
    ) async {
      await _pumpPanel(
        tester,
        size: const Size(768, 1024),
        contentWidth: 720,
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('design_customize_screenshot')),
        matchesGoldenFile('goldens/design_customize_tablet_portrait.png'),
      );
    });

    testWidgets('tablet landscape — vertical stack without overflow', (
      tester,
    ) async {
      await _pumpPanel(
        tester,
        size: const Size(1024, 768),
        contentWidth: 840,
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('design_customize_screenshot')),
        matchesGoldenFile('goldens/design_customize_tablet_landscape.png'),
      );
    });
  });
}
