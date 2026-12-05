import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/printer/data/esc_pos_receipt.dart';
import 'package:pos_mobile/features/printer/data/printer_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);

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
        'Receipt # 000012',
        'Nov 30, 2026 3:30 PM',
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
      final filipinoTestPrint = String.fromCharCodes(
        await testPrintBytes('Parts Shop', languageCode: 'fil'),
      );
      expect(
        filipinoTestPrint,
        contains('Test print sa Bluetooth'),
      );
      final filipinoRecoveryPrint = String.fromCharCodes(
        await recoveryCodeBytes('Parts Shop', 'ABCD', languageCode: 'fil'),
      );
      expect(filipinoRecoveryPrint, contains('Recovery code ng admin'));
      expect(filipinoRecoveryPrint, contains('Itago ito sa ligtas na lugar.'));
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

  test('old receipt snapshots remain readable and new receipts print in Filipino', () {
    const legacy =
        '''{"id":7,"createdAt":"2026-11-30T15:30:00.000","cashier":"Cashier","shopName":"Parts Shop","address":"","footer":"","customer":"Nina","vehicle":"Wave 125 · ABC 1234","items":[{"name":"Oil Filter","price":1250,"quantity":1}],"total":1250,"discount":0,"cash":2000}''';
    final oldReceipt = Receipt.decode(legacy);
    expect(oldReceipt.vehicle, 'Wave 125 · ABC 1234');
    expect(oldReceipt.languageCode, 'en');
    final oldText = receiptPrintLines(
      oldReceipt,
      columns: 48,
    ).map((line) => line.text).join(' ');
    expect(oldText, contains('Customer note: Wave 125'));
    expect(oldText, isNot(contains('Vehicle:')));

    final filipino = Receipt(
      id: 8,
      createdAt: DateTime(2026, 11, 30, 15, 30),
      cashier: 'Cashier',
      shopName: 'Parts Shop',
      address: '',
      footer: '',
      items: const [(name: 'Oil Filter', price: 1250, quantity: 1)],
      total: 1250,
      discount: 0,
      cash: 2000,
      customer: 'Nina',
      vehicle: 'Wave 125 · ABC 1234',
      languageCode: 'fil',
    );
    final filipinoText = receiptPrintLines(
      filipino,
      columns: 48,
    ).map((line) => line.text).join(' ');
    expect(filipinoText, contains('Tala ng customer: Wave 125'));
    expect(filipinoText, contains('KABUUAN'));
    expect(filipinoText, contains('Buod: 1 item - 1 piraso'));
  });
}
