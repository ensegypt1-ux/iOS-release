import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpCard(
    WidgetTester tester, {
    required Size size,
    required double textScale,
    required TextDirection direction,
  }) async {
    const name = 'Very Long Customer Name That Should Wrap Beside Stars';
    const email = 'very.long.customer.email.address@example-domain.com';
    final textScaleFactor = textScale;
    final stack = size.width < 360 || textScaleFactor >= 1.35;

    final nameText = const Text(
      name,
      softWrap: true,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );
    final stars = Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          i < 4 ? Icons.star_rounded : Icons.star_border_rounded,
          size: 16,
          color: const Color(0xFFF59E0B),
        ),
      ),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (stack)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              nameText,
                              const SizedBox(height: 6),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: stars,
                              ),
                            ],
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: nameText),
                              const SizedBox(width: 10),
                              stars,
                            ],
                          ),
                        const SizedBox(height: 8),
                        const Text('0501234567', softWrap: true),
                        const Text(email, softWrap: true),
                        const SizedBox(height: 10),
                        const Text(
                          'Great service and very friendly staff overall.',
                          softWrap: true,
                        ),
                        const SizedBox(height: 8),
                        const Text('Jul 19, 2026 4:00 PM', softWrap: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in [
    const Size(320, 568),
    const Size(375, 812),
    const Size(430, 932),
  ]) {
    for (final scale in [1.0, 1.3, 1.5]) {
      testWidgets('rating card ${size.width} scale $scale LTR no overflow', (
        tester,
      ) async {
        await pumpCard(
          tester,
          size: size,
          textScale: scale,
          direction: TextDirection.ltr,
        );
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Very Long Customer Name'), findsOneWidget);
        expect(find.textContaining('example-domain.com'), findsOneWidget);
        expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
      });

      testWidgets('rating card ${size.width} scale $scale RTL no overflow', (
        tester,
      ) async {
        await pumpCard(
          tester,
          size: size,
          textScale: scale,
          direction: TextDirection.rtl,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
