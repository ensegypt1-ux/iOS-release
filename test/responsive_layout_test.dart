import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/shared/widgets/app_button.dart';
import 'package:ens_owner_app/shared/widgets/catalog_responsive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpAt(
    WidgetTester tester, {
    required Size size,
    required double textScale,
    required Widget child,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.only(bottom: 24, top: 24),
          viewInsets: EdgeInsets.zero,
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(padding: const EdgeInsets.all(12), child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('responsive helpers', () {
    testWidgets('compact phone and dialog max width', (tester) async {
      late bool compact;
      late double dialogWidth;
      await pumpAt(
        tester,
        size: const Size(320, 640),
        textScale: 1,
        child: Builder(
          builder: (context) {
            compact = isCompactPhone(context);
            dialogWidth = dialogContentMaxWidth(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(compact, isTrue);
      expect(dialogWidth, lessThanOrEqualTo(320 - 32));
    });

    testWidgets('keyboard bottom padding includes insets', (tester) async {
      late double pad;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(bottom: 20),
            viewInsets: EdgeInsets.only(bottom: 280),
          ),
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                pad = keyboardBottomPadding(context, extra: 8);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(pad, 308);
    });
  });

  group('AppPrimaryButton', () {
    for (final scale in [1.0, 1.3, 1.5, 2.0]) {
      testWidgets('renders long label at textScale $scale without overflow', (
        tester,
      ) async {
        await pumpAt(
          tester,
          size: const Size(320, 640),
          textScale: scale,
          child: AppPrimaryButton(
            label:
                'Save branch delivery settings and continue to the next step',
            onPressed: () {},
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(AppPrimaryButton), findsOneWidget);
      });
    }
  });

  group('viewport smoke', () {
    final sizes = <Size>[
      const Size(320, 568),
      const Size(390, 844),
      const Size(430, 932),
    ];

    for (final size in sizes) {
      testWidgets(
        'primary + secondary buttons at ${size.width}x${size.height}',
        (tester) async {
          await pumpAt(
            tester,
            size: size,
            textScale: 1.5,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPrimaryButton(
                  label: 'إنشاء فرع جديد مع إعدادات التوصيل',
                  onPressed: null,
                ),
                SizedBox(height: 12),
                AppSecondaryButton(
                  label: 'Cancel and go back to delivery settings',
                  onPressed: null,
                ),
              ],
            ),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
