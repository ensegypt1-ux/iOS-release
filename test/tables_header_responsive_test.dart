import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/shared/widgets/mobile_floating_add_button.dart';
import 'package:ens_owner_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpHeader(
    WidgetTester tester, {
    required Size size,
    required double textScale,
    required TextDirection direction,
    required String addLabel,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.symmetric(vertical: 24),
        ),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              appBar: AppBar(
                leading: const BackButton(),
                leadingWidth: 48,
                title: const Text(
                  'Tables',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  AppBarAddAction(
                    label: addLabel,
                    secondary: true,
                    onPressed: () {},
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: const Text('Total tables: 1'),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: const ListTile(
                      title: Text(
                        'Table Very Long Name That Should Wrap Safely',
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text('Active'),
                      trailing: SizedBox(
                        width: 80,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Icon(Icons.link_rounded, size: 18),
                            Icon(Icons.edit_outlined, size: 18),
                          ],
                        ),
                      ),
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

  final sizes = <Size>[
    const Size(320, 568),
    const Size(375, 812),
    const Size(430, 932),
  ];
  final scales = <double>[1.0, 1.3, 1.5];

  for (final size in sizes) {
    for (final scale in scales) {
      testWidgets(
        'header/list no overflow ${size.width}x${size.height} scale $scale LTR',
        (tester) async {
          await pumpHeader(
            tester,
            size: size,
            textScale: scale,
            direction: TextDirection.ltr,
            addLabel: 'Add table',
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(AppBarAddAction), findsOneWidget);
          expect(find.textContaining('Total tables'), findsOneWidget);
        },
      );

      testWidgets(
        'header/list no overflow ${size.width}x${size.height} scale $scale RTL',
        (tester) async {
          await pumpHeader(
            tester,
            size: size,
            textScale: scale,
            direction: TextDirection.rtl,
            addLabel: 'إضافة طاولة',
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(AppBarAddAction), findsOneWidget);
        },
      );
    }
  }

  testWidgets('secondary add action uses outlined style on wide screens', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      size: const Size(400, 800),
      textScale: 1,
      direction: TextDirection.ltr,
      addLabel: 'Add table',
    );
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('narrow screens collapse add action to icon', (tester) async {
    await pumpHeader(
      tester,
      size: const Size(320, 640),
      textScale: 1,
      direction: TextDirection.ltr,
      addLabel: 'Add table',
    );
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
  });
}
