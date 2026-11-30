import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/printer/data/esc_pos_receipt.dart';
import 'package:pos_mobile/features/printer/data/printer_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'cashier can reach printer settings and cannot pair or change auto-print',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      const cashier = Session(
        user: LoginUser(2, 'Cashier'),
        role: UserRole.cashier,
        mustChangePin: false,
      );
      var session = cashier;
      final printer = PrinterRepository(db, () => session);

      expect(sessionRedirect(cashier, '/settings/printer'), isNull);
      expect(sessionRedirect(cashier, '/settings/users'), '/settings');
      await expectLater(
        printer.openPairing(),
        throwsA(isA<PrinterException>()),
      );
      expect(
        () => printer.setAutoPrint(true),
        throwsA(isA<PrinterException>()),
      );
      expect(await printer.autoPrintEnabled(), isFalse);

      session = const Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      await printer.setAutoPrint(true);
      session = cashier;
      expect(await printer.autoPrintEnabled(), isTrue);
    },
  );

  test(
    '58 mm ESC/POS receipt contains payment details and feeds paper',
    () async {
      final receipt = Receipt(
        id: 12,
        createdAt: DateTime(2026, 11, 30, 15, 30),
        cashier: 'Cashier One',
        shopName: 'Parts Shop',
        address: 'Manila',
        footer: 'Salamat!',
        items: [(name: 'Oil Filter', price: 1250, quantity: 2)],
        total: 2300,
        discount: 200,
        cash: 3000,
      );

      final bytes = await receiptBytes(receipt);
      final text = String.fromCharCodes(bytes);
      for (final line in [
        'Parts Shop',
        'Manila',
        'Receipt #000012',
        '2026-11-30 15:30:00',
        'Cashier: Cashier One',
        'Oil Filter',
        '2 x P12.50',
        'P25.00',
        'Discount',
        'P23.00',
        'P30.00',
        'P7.00',
        'Salamat!',
      ]) {
        expect(text, contains(line));
      }
      expect(bytes.take(2), [27, 64]);
      expect(bytes.skip(bytes.length - 3), [27, 100, 3]);
      expect(
        String.fromCharCodes(await testPrintBytes('Parts Shop')),
        contains('Bluetooth test print'),
      );
    },
  );

  test('receipt lines wrap within 32 and 48 columns and mark copies', () {
    final receipt = Receipt(
      id: 12,
      createdAt: DateTime(2026, 11, 30, 15, 30),
      cashier: 'Cashier',
      shopName: 'Parts Shop',
      address: '',
      footer: '',
      items: const [
        (
          name: 'Very long motorcycle accessory name with unsupported ₱ symbol',
          price: 1250,
          quantity: 2,
        ),
      ],
      total: 2300,
      discount: 200,
      cash: 3000,
      duplicate: true,
      voided: true,
      showBarcode: true,
    );
    for (final columns in [32, 48]) {
      final lines = receiptPrintLines(receipt, columns: columns);
      expect(lines, isNotEmpty);
      expect(lines.every((line) => line.text.length <= columns), isTrue);
      expect(lines.map((line) => line.text), contains('DUPLICATE COPY'));
      expect(lines.map((line) => line.text), contains('VOID'));
      expect(lines.map((line) => line.text).join(' '), contains('TOTAL'));
      expect(
        lines.map((line) => line.text).join(' '),
        contains('Summary: 1 item - 2 units'),
      );
    }
    expect(receipt.change, 700);
    expect(wrapReceiptText('A' * 80, 32).map((line) => line.length), [
      32,
      32,
      16,
    ]);
    expect(wrapReceiptText('A' * 80, 48).map((line) => line.length), [48, 32]);
  });
}
