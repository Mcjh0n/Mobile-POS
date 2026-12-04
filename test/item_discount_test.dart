import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:pos_mobile/features/printer/data/esc_pos_receipt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const admin = Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
  const cashier = Session(
    user: LoginUser(2, 'Ana'),
    role: UserRole.cashier,
    mustChangePin: false,
  );
  const pad = (id: 1, price: 8000, barcode: '001', quantity: 1);
  const nut = (id: 2, price: 155, barcode: '002', quantity: 1);
  late AppDatabase db;
  late Session session;
  late CheckoutRepository checkout;
  setUp(() async {
    session = admin;
    db = AppDatabase(NativeDatabase.memory());
    checkout = CheckoutRepository(db, () => session, () {});
    await db.customStatement('UPDATE users SET must_change_pin=0');
    await db.customStatement(
      "INSERT INTO users(name,role,pin_hash) SELECT 'Ana','cashier',pin_hash FROM users WHERE id=1",
    );
    await db.customStatement(
      "INSERT INTO products(name,barcode,category,category_id,cost,price,stock) VALUES ('Pad','001','Engine',1,6000,8000,5),('Nut','002','Engine',1,100,155,2)",
    );
  });
  tearDown(() => db.close());
  test('new sales apply and allocate only a cart discount', () async {
    session = cashier;
    Future<Receipt> pay() => checkout.checkout(
      [pad, nut],
      requestId: 'cart',
      discount: 101,
      cash: 9000,
      adminPin: '1234',
    );
    final receipts = await Future.wait([pay(), pay()]);
    final receipt = receipts.first;
    expect(receipt.id, receipts.last.id);
    expect(receipt.total, 8054);
    expect(receipt.change, 946);
    expect(receipt.itemDiscounts, isEmpty);
    final rows = await db
        .customSelect('SELECT * FROM sale_items ORDER BY id')
        .get();
    expect(rows.map((row) => row.read<int>('line_net')), [8000, 155]);
    expect(rows.map((row) => row.read<int>('discount_centavos')), [0, 0]);
    expect(rows.map((row) => row.read<String>('discount_type')), [
      'none',
      'none',
    ]);
    expect(rows.map((row) => row.read<int>('cart_discount_share')), [100, 1]);
    final audit = await db
        .customSelect(
          "SELECT action FROM audit_logs WHERE action IN ('discount_applied', 'item_discount_applied')",
        )
        .get();
    expect(audit.map((row) => row.read<String>('action')), [
      'discount_applied',
    ]);
  });

  test('historical item discounts still reconcile in receipts, reports, exports and voids', () async {
    session = cashier;
    final recorded = await checkout.checkout(
      [pad, nut],
      discount: 0,
      cash: 9000,
    );
    final historic = Receipt(
      id: recorded.id,
      createdAt: recorded.createdAt,
      cashier: recorded.cashier,
      shopName: recorded.shopName,
      address: recorded.address,
      footer: recorded.footer,
      items: recorded.items,
      itemDiscounts: const {
        0: (description: 'Disc 10% (Suki)', amount: 800),
        1: (description: 'Disc (Bulk)', amount: 20),
      },
      total: 7234,
      discount: 101,
      cash: 8000,
    );
    await db.customStatement(
      'UPDATE sales SET total = 7234, discount = 101, cash_received = 8000, '
      'change = 766, receipt_snapshot = ? WHERE id = ?',
      [historic.encode(), historic.id],
    );
    await db.customStatement(
      "UPDATE sale_items SET discount_centavos = 800, discount_type = 'percent', "
      "discount_percent = 10, discount_reason = 'Suki', line_net = 7200, "
      'cart_discount_share = 100 WHERE sale_id = ? AND product_id = 1',
      [historic.id],
    );
    await db.customStatement(
      "UPDATE sale_items SET discount_centavos = 20, discount_type = 'fixed', "
      "discount_reason = 'Bulk', line_net = 135, cart_discount_share = 1 "
      'WHERE sale_id = ? AND product_id = 2',
      [historic.id],
    );
    session = admin;
    final sales = SalesRepository(db, () => session, () {});
    final receipt = (await sales.detail(historic.id)).receipt;
    expect(receipt.total, 7234);
    expect(receipt.change, 766);
    expect(receipt.itemDiscounts, historic.itemDiscounts);
    for (final width in [32, 48]) {
      final printReceipt = Receipt.decode(
        receipt.encode().replaceFirst(
          '"paperWidth":58',
          width == 32 ? '"paperWidth":58' : '"paperWidth":80',
        ),
      );
      final printed = String.fromCharCodes(await receiptBytes(printReceipt));
      expect(printed, contains('  Disc 10% (Suki)  -P8.00'));
      final lines = receiptPrintLines(
        Receipt.decode(receipt.encode()),
        columns: width,
      ).map((l) => l.text).toList();
      expect(lines.every((l) => l.length <= width), isTrue);
      expect(lines, contains('  Disc 10% (Suki)  -P8.00'));
      expect(lines, contains('  Disc (Bulk)  -P0.20'));
      for (final (label, value) in [
        ('Subtotal', 'P73.35'),
        ('Discount', 'P1.01'),
        ('TOTAL', 'P72.34'),
      ]) {
        expect(lines.singleWhere((s) => s.startsWith(label)), endsWith(value));
      }
    }
    final day = localDay(DateTime.now());
    final range = SalesRange(day, day);
    final report = await sales.rangeReport(range);
    expect(report.adminProfit!.profit, 1134);
    expect(report.items.fold<int>(0, (s, i) => s + i.profit!), 1134);
    final sheet = Excel.decodeBytes(
      await sales.exportRange(range, items: true),
    )['Items Sold'];
    for (final (index, expected) in [(7, 8155), (8, 820), (9, 7234)]) {
      final sum = sheet.rows
          .skip(9)
          .take(2)
          .fold<int>(
            0,
            (s, row) =>
                s +
                switch (row[index]!.value) {
                  DoubleCellValue(:final value) => (value * 100).round(),
                  IntCellValue(:final value) => value * 100,
                  _ => throw StateError('Expected a peso amount'),
                },
          );
      expect(sum, expected);
      expect(sheet.rows.last[index]!.value, isA<FormulaCellValue>());
    }
    await sales.reverse(receipt.id, SaleReversal.voided, '1234');
    expect((await sales.detail(receipt.id)).receipt.total, 7234);
    expect((await sales.rangeReport(range)).total, 0);
    expect(
      (await db.customSelect('SELECT stock FROM products ORDER BY id').get())
          .map((r) => r.read<int>('stock')),
      [5, 2],
    );
  });
  test(
    'cashier cart discounts require an admin PIN and preserve lockout',
    () async {
      session = cashier;
      await expectLater(
        checkout.checkout([pad], discount: 1, cash: 8000),
        throwsA(
          isA<CheckoutException>().having(
            (e) => e.message,
            'message',
            contains('admin PIN'),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await expectLater(
          checkout.checkout([pad], discount: 1, cash: 8000, adminPin: '7890'),
          throwsA(isA<CheckoutException>()),
        );
      }
      await expectLater(
        checkout.checkout([pad], discount: 1, cash: 8000, adminPin: '1234'),
        throwsA(
          isA<CheckoutException>().having(
            (e) => e.message,
            'lockout',
            contains('Try again'),
          ),
        ),
      );
      expect(await db.customSelect('SELECT id FROM sales').get(), isEmpty);
    },
  );
}
