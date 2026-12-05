import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';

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

  test('LOW is inclusive and uses each product’s own threshold', () {
    Product tire(int stock, int min) => Product(
      name: 'Tire',
      barcode: '1',
      category: 'Tires',
      price: 100,
      stock: stock,
      lowStockLevel: min,
    );
    expect(tire(45, 60).isLow, isTrue);
    expect(tire(45, 5).isLow, isFalse);
    expect(tire(5, 5).isLow, isTrue);
    expect(tire(0, 0).isLow, isTrue);
    expect(tire(2, 5).isLow, isTrue);
    expect(tire(50, 5).isLow, isFalse);
  });

  test('shared range is inclusive, excludes reversals and reconciles net item sales', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var session = admin;
    final repository = SalesRepository(db, () => session, () {});
    final inventory = InventoryRepository(db, () => session, () {});
    final day = localDay(DateTime.now());
    final start = nextDay(day, -6);
    expect(() => SalesRange(day, nextDay(day)), throwsArgumentError);
    expect(() => SalesRange(day, start), throwsArgumentError);
    final range = SalesRange(start, day);
    expect(range.endExclusive, nextDay(day));
    expect(sessionRedirect(cashier, '/inventory/product/1'), isNull);
    expect(sessionRedirect(cashier, '/inventory/edit/1'), '/inventory');

    await db.customStatement(
      "INSERT INTO products (name, barcode, category, category_id, cost, price, stock) VALUES "
      "('Tire', '001', 'Tires and Wheels', (SELECT id FROM categories WHERE name = 'Tires and Wheels'), 140, 900, 45), "
      "('Pad', '002', 'Brakes', (SELECT id FROM categories WHERE name = 'Brakes'), 100, 700, 8)",
    );
    Future<void> sale(int id, DateTime created, {bool reversed = false}) async {
      await db.customStatement(
        'INSERT INTO sales (id, user_id, created_at, total, discount, cash_received, change) VALUES (?, 1, ?, 499, 1, 499, 0)',
        [id, created.toUtc().toString().substring(0, 19)],
      );
      await db.customStatement(
        "INSERT INTO sale_items (sale_id, product_id, product_name, quantity, unit_price, unit_cost) VALUES (?, 1, 'Tire', 2, 151, 140), (?, 2, 'Pad', 1, 198, 100)",
        [id, id],
      );
      if (reversed) {
        await db.customStatement(
          "INSERT INTO sale_reversals (sale_id, admin_id, kind) VALUES (?, 1, 'voided')",
          [id],
        );
      }
    }

    await sale(1, start);
    await sale(2, range.endExclusive.subtract(const Duration(seconds: 1)));
    await sale(3, range.endExclusive);
    await sale(4, start.subtract(const Duration(seconds: 1)));
    await sale(5, day, reversed: true);

    var report = await repository.rangeReport(range);
    expect(report.transactions.map((sale) => sale.id), [2, 5, 1]);
    expect(report.transactions.first.quantity, 3);
    expect(report.count, 2);
    expect(report.buckets.length, 7);
    expect(report.buckets.first.total, 499);
    expect(report.buckets.last.total, 499);
    expect(report.quantity, 6);
    expect(report.total, 998);
    expect(
      report.items.fold(0, (sum, item) => sum + item.amount),
      report.total,
    );
    final item = report.items.singleWhere((row) => row.barcode == '001');
    expect(item.amount, 602);
    expect(item.cost, 560);
    expect(item.profit, 42);
    expect(item.sales.map((sale) => sale.receiptId), [2, 1]);
    expect(
      (await repository.rangeReport(SalesRange(nextDay(day, -31), day)))
          .buckets
          .length,
      5,
    );
    expect(
      (await repository.rangeReport(
        SalesRange(DateTime(day.year - 1, day.month), day),
      )).buckets.length,
      13,
    );
    final excel = Excel.decodeBytes(
      await repository.exportRange(range, items: true),
    );
    expect(
      excel['Items Sold'].rows.first[1]?.value,
      TextCellValue('${isoDay(start)} to ${isoDay(day)}'),
    );
    expect(excel['Items Sold'].rows[1][1]?.value, DoubleCellValue(9.98));
    expect(excel['Items Sold'].rows[9][3]?.value, DoubleCellValue(6.02));
    expect(
      excel['Items Sold'].rows[9][3]?.cellStyle?.numberFormat.formatCode,
      '#,##0.00',
    );
    expect(excel['Items Sold'].rows.last[3]?.value, isA<FormulaCellValue>());
    final filipinoExcel = Excel.decodeBytes(
      await repository.exportRange(range, items: true, languageCode: 'fil'),
    );
    expect(
      filipinoExcel['Items Sold'].rows[8][0]?.value,
      TextCellValue('Produkto'),
    );
    expect(
      filipinoExcel['Items Sold'].rows[8][2]?.value,
      TextCellValue('Dami'),
    );
    final transactionsExcel = Excel.decodeBytes(
      await repository.exportRange(range, items: false),
    );
    expect(
      transactionsExcel['Transactions'].rows[1][1]?.value,
      isA<DateTimeCellValue>(),
    );
    expect(
      transactionsExcel['Transactions'].rows[1][4]?.value,
      DoubleCellValue(4.99),
    );
    expect(
      transactionsExcel['Transactions'].rows.last[4]?.value,
      isA<FormulaCellValue>(),
    );

    session = cashier;
    await expectLater(
      repository.rangeReport(range),
      throwsA(isA<SalesException>()),
    );
    final cashierItems = (await repository.cashierSales(range)).items;
    expect(
      cashierItems.firstWhere((item) => item.barcode == '001').quantity,
      4,
    );
    expect(cashierItems.first.category, isNotEmpty);
    await expectLater(
      repository.exportRange(range, items: true),
      throwsA(isA<SalesException>()),
    );
    await expectLater(inventory.archive(1), throwsA(isA<InventoryException>()));
    session = admin;
    await expectLater(inventory.delete(1), throwsA(isA<InventoryException>()));
    await inventory.archive(1);
    expect((await inventory.list()).map((item) => item.barcode), ['002']);
    expect(
      (await repository.rangeReport(range)).items
          .where((item) => item.barcode == '001')
          .single
          .quantity,
      4,
    );
  });
}
