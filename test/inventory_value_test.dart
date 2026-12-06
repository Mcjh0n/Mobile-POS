import 'dart:async';

import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/inventory_value.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/inventory/presentation/inventory_value_card.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';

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

void main() {
  testWidgets('collapsed inventory value keeps label and amount on one row', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 360,
              child: InventoryValueCard(
                value: const InventoryValue(cost: 123450),
                expanded: false,
                onToggle: () {},
                onMissingCost: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final labelCenter = tester.getCenter(find.text('Inventory value'));
    final amountCenter = tester.getCenter(find.text('P1,234.50'));
    expect((labelCenter.dy - amountCenter.dy).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  test(
    'valuation filters, warnings, and Excel use the same integer centavos',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = InventoryRepository(db, () => admin, () {});
      for (final fields in [
        ['Oil Filter', '001', 'Engine', '12.34', '20.50', '3', '1'],
        ['Brake Pad', '002', 'Brakes', '0', '80', '2', '1'],
        ['Empty Filter', '003', 'Engine', '500', '800', '0', '1'],
        ['Archived Part', '004', 'Engine', '100', '200', '8', '1'],
        ['Negative Part', '005', 'Engine', '100', '200', '1', '1'],
      ]) {
        await repo.save(Product.fromFields(fields), reason: 'Initial stock');
      }
      final items = await repo.list();
      Product withBarcode(String code) =>
          items.singleWhere((item) => item.barcode == code);
      await repo.archive(withBarcode('004').id!);
      await db.customStatement('PRAGMA ignore_check_constraints = ON');
      await db.customStatement(
        "UPDATE products SET stock = -1 WHERE barcode = '005'",
      );
      await db.customStatement('PRAGMA ignore_check_constraints = OFF');

      final totals = await repo.value();
      expect(totals.cost, 3702);
      expect(totals.retail, 22150);
      expect(totals.potentialProfit, 18448);
      expect(
        (
          totals.products,
          totals.units,
          totals.missingCost,
          totals.negativeStock,
        ),
        (2, 5, 1, 1),
      );
      expect(totals.categories.map((category) => category.name), [
        'Engine',
        'Brakes',
      ]);
      expect(
        totals.categories.fold<int>(0, (sum, category) => sum + category.cost),
        totals.cost,
      );
      expect(
        (await repo.value(
          filter: (
            search: 'FILTER',
            categoryId: withBarcode('001').categoryId,
            lowOnly: false,
          ),
        )).cost,
        totals.cost,
      );
      expect(
        (await repo.value(
          filter: (search: '002', categoryId: null, lowOnly: false),
        )).retail,
        16000,
      );
      expect(
        (await repo.value(
          filter: (
            search: 'Pad',
            categoryId: withBarcode('001').categoryId,
            lowOnly: false,
          ),
        )).products,
        0,
      );

      final book = Excel.decodeBytes(await repo.exportExcel());
      final sheet = book['Inventory'];
      expect(sheet.rows.first[7]?.value, TextCellValue('Total cost (PHP)'));
      expect(sheet.rows.first[8]?.value, TextCellValue('Retail value (PHP)'));
      final activeRows = sheet.rows.skip(1).take(sheet.maxRows - 2);
      int totalFromProducts(int column) => activeRows.fold<int>(0, (sum, row) {
        final stock = (row[3]!.value as IntCellValue).value;
        return sum + (stock > 0 ? stock * _cents(row[column]!.value) : 0);
      });
      expect(totalFromProducts(6), totals.cost);
      expect(totalFromProducts(5), totals.retail);
      expect(sheet.rows.last[7]?.value, isA<FormulaCellValue>());
      expect(sheet.rows.last[8]?.value, isA<FormulaCellValue>());
      final summary = book['Summary'];
      expect(_cents(summary.rows[1][3]!.value), totals.cost);
      expect(_cents(summary.rows[1][4]!.value), totals.retail);
      expect(_cents(summary.rows[1][5]!.value), totals.potentialProfit);
      expect(_cents(summary.rows[2][3]!.value), totals.categories.first.cost);
      expect(
        summary.rows[1][3]?.cellStyle?.numberFormat.formatCode,
        '#,##0.00',
      );
    },
  );

  test('values 5,000 stocked products with 64-bit integer totals', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement('''
      WITH RECURSIVE numbers(n) AS (
        SELECT 1 UNION ALL SELECT n + 1 FROM numbers WHERE n < 5000
      )
      INSERT INTO products(name, barcode, category, category_id, cost, price, stock, low_stock_level)
      SELECT 'Part ' || n, 'P' || n, 'Engine',
        (SELECT id FROM categories WHERE name = 'Engine'),
        10000000000, 11000000000, 100000, 0
      FROM numbers
    ''');
    final value = await InventoryRepository(db, () => admin, () {}).value();
    expect(value.products, 5000);
    expect(value.units, 500000000);
    expect(value.cost, 5000000000000000000);
    expect(value.retail, 5500000000000000000);
    expect(value.potentialProfit, 500000000000000000);
  });

  test('active valuation refreshes after sale and restock and clears on role change', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sessionProvider.overrideWith(_SwitchableSession.new),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final inventory = container.read(inventoryRepositoryProvider);
    await inventory.save(
      Product.fromFields(['Filter', '001', 'Engine', '10', '25', '4', '1']),
      reason: 'Initial stock',
    );
    final item = (await inventory.list()).single;
    final provider = inventoryValueProvider(allInventoryValue);
    Future<void> waitForCost(int cost, Future<void> Function() action) async {
      final ready = Completer<void>();
      final subscription = container.listen(provider, (_, next) {
        if (next.asData?.value.cost == cost && !ready.isCompleted) {
          ready.complete();
        }
      }, fireImmediately: true);
      try {
        await action();
        await ready.future.timeout(const Duration(seconds: 10));
      } finally {
        subscription.close();
      }
    }

    await waitForCost(4000, () async {});
    await waitForCost(3000, () async {
      await container
          .read(checkoutRepositoryProvider)
          .checkout(
            [
              (
                id: item.id!,
                barcode: item.barcode,
                quantity: 1,
                price: item.price,
              ),
            ],
            discount: 0,
            cash: 2500,
          );
    });
    await waitForCost(6000, () async {
      await inventory.restock(productId: item.id!, quantity: 3);
    });
    final preferences = container.read(settingsRepositoryProvider);
    expect(await preferences.inventoryDisplay(), (
      showOnHome: true,
      expanded: true,
    ));
    await preferences.setInventoryDisplay(showOnHome: false);
    await preferences.setInventoryDisplay(expanded: false);
    expect(await preferences.inventoryDisplay(), (
      showOnHome: false,
      expanded: false,
    ));

    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    expect(subscription.read().value?.cost, 6000);
    (container.read(sessionProvider.notifier) as _SwitchableSession)
        .useCashier();
    expect(subscription.read().hasError, isTrue);
    expect(subscription.read().hasValue, isFalse);
    await expectLater(inventory.value(), throwsA(isA<InventoryException>()));
    await expectLater(
      inventory.exportExcel(),
      throwsA(isA<InventoryException>()),
    );
    await expectLater(
      preferences.inventoryDisplay(),
      throwsA(isA<SettingsException>()),
    );
    expect((await inventory.list()).single.cost, isNull);
  });
}

int _cents(CellValue? value) => switch (value) {
  IntCellValue(:final value) => value * 100,
  DoubleCellValue(:final value) => (value * 100).round(),
  _ => throw StateError('Expected numeric money cell.'),
};

class _SwitchableSession extends SessionController {
  @override
  Session build() => admin;

  void useCashier() => state = cashier;
}
