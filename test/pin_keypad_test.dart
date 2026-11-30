import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/features/auth/presentation/pin_screen.dart';

void main() {
  for (final size in [const Size(360, 640), const Size(412, 915)]) {
    for (final textScale in [1.0, 1.3]) {
      testWidgets('keypad taps exact digits at ${size.width}x${size.height}, '
          'text scale $textScale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final entered = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(textScale),
              ),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: size.width - 32,
                    child: PinKeypad(enabled: true, onKey: entered.add),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        for (final digit in '1234567890'.split('')) {
          final key = find.byKey(ValueKey('pin-key-$digit'));
          await tester.ensureVisible(key);
          final rect = tester.getRect(key);
          expect(rect.height, greaterThanOrEqualTo(72));
          await tester.tapAt(rect.center);
          await tester.pump();
          expect(entered.removeLast(), digit);
        }
      });
    }
  }
}
