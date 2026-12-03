import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/pin_hash.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';

void main() {
  const admin = Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
  const cashier = Session(
    user: LoginUser(2, 'Cashier'),
    role: UserRole.cashier,
    mustChangePin: false,
  );

  test('profit snapshots, discount, negative profit, partial and full refund, exports, and role access', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var session = admin;
    final checkout = CheckoutRepository(db, () => session, () {});
    final sales = SalesRepository(db, () => session, () {});
    final now = DateTime.now();
    final day = localDay(now);
    final range = SalesRange(day, day);

    await db.customStatement(
      "INSERT INTO products (name, barcode, category, category_id, cost, price, stock) VALUES "
      "('Tire', '001', 'Tires and Wheels', (SELECT id FROM categories WHERE name = 'Tires and Wheels'), 10000, 20000, 10), "
      "('Loss item', '002', 'Others', (SELECT id FROM categories WHERE name = 'Others'), 30000, 20000, 10)",
    );
    await db.customStatement(
      'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
      [PinHash.create('2468')],
    );

    final discounted = await checkout.checkout(
      [(id: 1, barcode: '001', price: 20000, quantity: 2)],
      discount: 5000,
      cash: 40000,
    );
    final loss = await checkout.checkout(
      [(id: 2, barcode: '002', price: 20000, quantity: 1)],
      discount: 0,
      cash: 20000,
    );
    await db.customStatement(
      'INSERT INTO expenses(expense_date,amount_centavos,category_id,note,created_by,client_request_id) '
      'VALUES(?,?,?,?,?,?)',
      [
        now.toUtc().toIso8601String(),
        1234,
        (await db
                .customSelect(
                  "SELECT id FROM expense_categories WHERE name='Supplies'",
                )
                .getSingle())
            .read<int>('id'),
        'sample expense',
        1,
        'profit-expense-sample',
      ],
    );
    expect(discounted.total, 35000);
    expect(loss.total, 20000);

    var report = await sales.rangeReport(range);
    expect(report.total, 55000);
    expect(report.count, 2);
    expect(report.adminProfit?.cost, 50000);
    expect(report.adminProfit?.profit, 5000);
    expect(
      report.expenseBuckets.fold<int>(0, (sum, row) => sum + row.total),
      1234,
    );
    expect(report.adminProfit?.marginPercent(report.total), closeTo(9.09, .01));
    expect(report.adminProfit?.transactions[discounted.id]?.profit, 15000);
    expect(report.adminProfit?.transactions[loss.id]?.profit, -10000);
    expect(
      report.items.fold<int>(0, (sum, item) => sum + item.amount),
      report.total,
    );
    expect(
      report.items.fold<int>(0, (sum, item) => sum + item.profit!),
      report.adminProfit!.profit,
    );
    expect(
      (await sales.report(SalesPeriod.daily, now: now)).adminProfit?.profit,
      5000,
    );

    await db.customStatement('UPDATE products SET cost = 99999 WHERE id = 1');
    report = await sales.rangeReport(range);
    expect(report.adminProfit?.transactions[discounted.id]?.cost, 20000);
    expect(
      report.items.singleWhere((item) => item.barcode == '001').cost,
      20000,
    );

    final salesExcel = Excel.decodeBytes(
      await sales.exportRange(range, items: false),
    );
    expect(_number(salesExcel['Summary'].rows[1][1]?.value), 550);
    expect(_number(salesExcel['Summary'].rows[3][1]?.value), 500);
    expect(_number(salesExcel['Summary'].rows[4][1]?.value), 50);
    expect(_number(salesExcel['Summary'].rows[7][1]?.value), 12.34);
    expect(_number(salesExcel['Summary'].rows[8][1]?.value), 37.66);
    expect(salesExcel['Summary'].rows.last[4]?.value, isA<FormulaCellValue>());
    expect(_number(salesExcel['Transactions'].rows[2][9]?.value), 200);
    expect(_number(salesExcel['Transactions'].rows[2][10]?.value), 150);
    final transactionRows = salesExcel['Transactions'].rows.skip(1).take(2);
    expect(
      transactionRows.fold<num>(0, (sum, row) => sum + _number(row[4]?.value)),
      report.total / 100,
    );
    expect(
      transactionRows.fold<num>(0, (sum, row) => sum + _number(row[10]?.value)),
      report.adminProfit!.profit / 100,
    );
    expect(
      salesExcel['Transactions'].rows[2][9]?.cellStyle?.numberFormat.formatCode,
      '#,##0.00',
    );
    expect(
      salesExcel['Transactions'].rows.last[10]?.value,
      isA<FormulaCellValue>(),
    );
    final itemExcel = Excel.decodeBytes(
      await sales.exportRange(range, items: true),
    );
    expect(_number(itemExcel['Items Sold'].rows[1][1]?.value), 550);
    expect(
      itemExcel['Items Sold'].rows.last[5]?.value,
      isA<FormulaCellValue>(),
    );

    await db.customStatement(
      'UPDATE sales SET total = total - 5000 WHERE id = ?',
      [discounted.id],
    );
    report = await sales.rangeReport(range);
    expect(report.total, 50000);
    expect(report.adminProfit?.transactions[discounted.id]?.profit, 10000);

    session = admin;
    await sales.reverse(loss.id, SaleReversal.refunded, '2468');
    report = await sales.rangeReport(range);
    expect(
      report.transactions.where((sale) => sale.reversal == null).length,
      1,
    );
    expect(report.total, 30000);
    expect(report.adminProfit?.profit, 10000);

    session = cashier;
    await expectLater(sales.rangeReport(range), throwsA(isA<SalesException>()));
    await expectLater(
      sales.report(SalesPeriod.daily),
      throwsA(isA<SalesException>()),
    );
    final wideRequest = SalesRange(null, day);
    expect((await sales.cashierSales(wideRequest)).transactions, hasLength(2));
    expect((await sales.receiptForReprint(discounted.id)).duplicate, isTrue);
    final outsideWindow = nextDay(day, -7);
    await db.customStatement('UPDATE sales SET created_at = ? WHERE id = ?', [
      outsideWindow.toUtc().toString().substring(0, 19),
      loss.id,
    ]);
    expect(
      (await sales.cashierSales(wideRequest)).transactions.single.id,
      discounted.id,
    );
    expect(
      (await sales.cashierSales(SalesRange(null, outsideWindow))).transactions,
      isEmpty,
    );
    await expectLater(sales.detail(loss.id), throwsA(isA<SalesException>()));
    expect((await sales.detail(discounted.id)).adminProfit, isNull);
    await expectLater(
      sales.exportRange(range, items: true),
      throwsA(isA<SalesException>()),
    );
    await expectLater(
      sales.exportExcel(SalesPeriod.daily),
      throwsA(isA<SalesException>()),
    );
    await expectLater(
      sales.reverse(discounted.id, SaleReversal.voided, '8642'),
      throwsA(isA<SalesException>()),
    );
    await sales.reverse(discounted.id, SaleReversal.voided, '2468');
    expect(
      (await sales.detail(discounted.id)).sale.reversal,
      SaleReversal.voided,
    );
    expect((await sales.cashierSales(wideRequest)).items, isEmpty);
  });

  test('missing unit costs are counted for the admin notice', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    const session = admin;
    final checkout = CheckoutRepository(db, () => session, () {});
    final sales = SalesRepository(db, () => session, () {});
    final now = DateTime.now();
    final day = localDay(now);
    await db.customStatement(
      "INSERT INTO products (name, barcode, category, category_id, cost, price, stock) "
      "VALUES ('No cost', '003', 'Others', (SELECT id FROM categories WHERE name = 'Others'), 0, 12350, 2)",
    );
    await checkout.checkout(
      [(id: 1, barcode: '003', price: 12350, quantity: 1)],
      discount: 0,
      cash: 12350,
    );
    final report = await sales.rangeReport(SalesRange(day, day));
    expect(report.adminProfit?.noCostItems, 1);
    expect(report.adminProfit?.transactions.values.single.noCostItems, 1);
    expect(report.items.single.cost, 0);
    expect(report.items.single.profit, 12350);
    final excel = Excel.decodeBytes(
      await sales.exportRange(SalesRange(day, day), items: true),
    );
    expect(excel['Items Sold'].rows[9][3]?.value, DoubleCellValue(123.5));
    expect(
      excel['Items Sold'].rows[9][3]?.cellStyle?.numberFormat.formatCode,
      '#,##0.00',
    );
  });
}

num _number(CellValue? cell) => switch (cell) {
  IntCellValue(:final value) => value,
  DoubleCellValue(:final value) => value,
  _ => throw StateError('Expected an Excel numeric cell, got $cell'),
};
