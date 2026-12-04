import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/cashier/presentation/receipt_screen.dart';
import 'package:pos_mobile/features/printer/data/printer_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader(PosStyle.family)
      ..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'));
    await loader.load();
  });

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'payment complete at ${size.width.toInt()}px and $scale× meets accessibility guidelines',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                printerRepositoryProvider.overrideWithValue(
                  _UnsupportedPrinter(),
                ),
                printerConnectedProvider.overrideWith((ref) async => false),
              ],
              child: MaterialApp(
                theme: buildAppTheme(),
                home: ReceiptScreen(
                  receipt: Receipt(
                    id: 21,
                    createdAt: DateTime(2026, 11, 30, 18),
                    cashier: 'Cashier',
                    shopName: 'Parts Shop',
                    address: 'Manila',
                    footer: 'Salamat po!',
                    items: const [
                      (name: 'Oil Filter', price: 8000, quantity: 1),
                    ],
                    total: 8000,
                    discount: 0,
                    cash: 10000,
                  ),
                  onDone: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.text('Connect printer to print'),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('Connect printer to print'), findsOneWidget);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await tester.scrollUntilVisible(
            find.text('New sale'),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('New sale'), findsOneWidget);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

class _UnsupportedPrinter implements PrinterRepository {
  @override
  bool get supported => false;

  @override
  Future<String?> configuredPrinterAddress() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
