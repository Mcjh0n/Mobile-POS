import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:pos_mobile/features/printer/data/esc_pos_receipt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/cashier/domain/item_discount.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';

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
  const ten = ItemDiscount(true, 1000, reason: 'Suki');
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
  test('integer centavos and half-cent ties', () {
    expect(ItemDiscount.parseValue('0.005'), 1);
    expect(ItemDiscount.parseValue('0.0049'), 0);
    expect(ten.amount(155), 16);
    expect(ten.amount(154), 15);
    expect(ItemDiscount(false, centavosFromPesoInput('0.05')).amount(155), 5);
    expect(const ItemDiscount(true, 1250).amount(100), 13);
  });
  test(
    'discounts, approval, retry, receipts, reports, export and void reconcile',
    () async {
      final settings = SettingsRepository(db, () => session, () {});
      await settings.setItemDiscountLimit(10);
      session = cashier;
      final a = await checkout.approveItemDiscount(pad, ten, 'cart');
      await expectLater(
        checkout.approveItemDiscount(
          nut,
          const ItemDiscount(false, 156),
          'cart',
        ),
        throwsA(isA<CheckoutException>()),
      );
      await expectLater(
        settings.setItemDiscountLimit(100),
        throwsA(isA<SettingsException>()),
      );
      const fixed = ItemDiscount(false, 20, reason: 'Bulk');
      await expectLater(
        checkout.approveItemDiscount(nut, fixed, 'cart'),
        throwsA(isA<DiscountPinRequired>()),
      );
      final b = await checkout.approveItemDiscount(
        nut,
        fixed,
        'cart',
        adminPin: '1234',
      );
      Future<Receipt> pay() => checkout.checkout(
        [pad, nut],
        itemDiscounts: {1: a, 2: b},
        requestId: 'cart',
        discount: 101,
        cash: 8000,
        adminPin: '1234',
      );
      final receipts = await Future.wait([pay(), pay()]);
      expect(receipts.first.id, receipts.last.id);
      final receipt = receipts.first;
      expect(receipt.total, 7234);
      expect(receipt.change, 766);
      final rows = await db
          .customSelect('SELECT * FROM sale_items ORDER BY id')
          .get();
      expect(rows.map((r) => r.read<int>('line_net')), [7200, 135]);
      expect(rows.map((r) => r.read<int>('cart_discount_share')), [100, 1]);
      final audit = await db
          .customSelect(
            "SELECT * FROM audit_logs WHERE action='item_discount_applied' ORDER BY id",
          )
          .get();
      expect(audit.length, 2);
      expect(audit.last.read<int>('actor_user_id'), 2);
      expect(audit.last.read<String>('details'), contains('approver: 1'));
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
          expect(
            lines.singleWhere((s) => s.startsWith(label)),
            endsWith(value),
          );
        }
      }
      session = admin;
      final sales = SalesRepository(db, () => session, () {});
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
    },
  );
  test('default policy requires PIN and failures share cart lockout', () async {
    session = cashier;
    await expectLater(
      checkout.approveItemDiscount(pad, ten, 'cart'),
      throwsA(isA<DiscountPinRequired>()),
    );
    for (var i = 0; i < 4; i++) {
      await expectLater(
        checkout.approveItemDiscount(pad, ten, 'cart', adminPin: '7890'),
        throwsA(isA<CheckoutException>()),
      );
    }
    await expectLater(
      checkout.checkout([pad], discount: 1, cash: 8000, adminPin: '7890'),
      throwsA(isA<CheckoutException>()),
    );
    await expectLater(
      checkout.approveItemDiscount(pad, ten, 'cart', adminPin: '1234'),
      throwsA(
        isA<CheckoutException>().having(
          (e) => e.message,
          'lockout',
          contains('Try again'),
        ),
      ),
    );
    expect(await db.customSelect('SELECT id FROM sales').get(), isEmpty);
  });
}
