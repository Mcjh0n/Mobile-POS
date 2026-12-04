import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/core/db/stock_repository.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/inventory/data/excel_inventory.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/inventory/presentation/quick_add_stock_sheet.dart';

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

  test('cashier gets the inventory list but cannot open admin routes', () {
    expect(sessionRedirect(cashier, '/inventory'), isNull);
    for (final path in ['add', 'edit/1', 'import']) {
      expect(sessionRedirect(cashier, '/inventory/$path'), '/inventory');
      expect(sessionRedirect(admin, '/inventory/$path'), isNull);
    }
  });

  test(
    'stock writes and logs are atomic, and cashier cannot change products',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      Session? session = admin;
      final repository = InventoryRepository(db, () => session, () {});
      final original = Product.fromFields([
        'Filter',
        '001',
        'Engine',
        '12.50',
        '20',
        '4',
        '1',
      ]);
      await repository.save(original, reason: 'Initial stock');
      final item = (await repository.list()).single;
      expect(item.cost, 1250);
      final update = Product.fromFields([
        'Filter',
        '001',
        'Engine',
        '13',
        '22',
        '1',
        '1',
      ]);
      await expectLater(
        repository.save(update, id: item.id, reason: ''),
        throwsA(isA<InventoryException>()),
      );
      expect((await repository.list()).single.stock, 4);
      expect((await repository.list()).single.price, 2000);

      await repository.importProducts([update]);
      final updated = (await repository.list()).single;
      expect(updated.id, item.id);
      expect(updated.isLow, isTrue);
      session = cashier;
      expect((await repository.list()).single.cost, isNull);
      await expectLater(
        repository.save(update, reason: 'Change'),
        throwsA(isA<InventoryException>()),
      );
      await expectLater(
        repository.delete(item.id!),
        throwsA(isA<InventoryException>()),
      );
      await expectLater(
        repository.importProducts([update]),
        throwsA(isA<InventoryException>()),
      );

      session = admin;
      await repository.delete(item.id!);
      expect(await repository.list(), isEmpty);
      final logs = await db
          .customSelect(
            'SELECT user_id, previous_stock, new_stock, reason FROM stock_logs ORDER BY id',
          )
          .get();
      expect(logs.map((row) => row.data.values.toList()).toList(), [
        [1, 0, 4, 'Initial stock'],
        [1, 4, 1, 'Excel import'],
        [1, 1, 0, 'Product deleted'],
      ]);
    },
  );

  test('quick restock is audited, undo writes a reversal, and access is admin-only', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Session? session = admin;
    final inventory = InventoryRepository(db, () => session, () {});
    await inventory.save(
      Product.fromFields([
        'Tire',
        'T-1',
        'Tires',
        '12.50',
        '20.00',
        '46',
        '50',
      ]),
      reason: 'Initial stock',
    );
    final tire = (await inventory.list()).single;
    expect(tire.isLow, isTrue);

    final restock = await inventory.restock(
      productId: tire.id!,
      quantity: 5,
      note: 'Delivery receipt 42',
      newCost: 15_000,
    );
    expect(restock.quantity, 5);
    expect(restock.previousStock, 46);
    expect(restock.stock, 51);
    expect((await inventory.list()).single.isLow, isFalse);
    final log = await db
        .customSelect(
          'SELECT user_id, previous_stock, new_stock, reason, note, previous_cost, new_cost '
          'FROM stock_logs WHERE id = ?',
          variables: [Variable(restock.logId)],
        )
        .getSingle();
    expect(log.read<int>('user_id'), admin.user.id);
    expect(log.read<int>('previous_stock'), 46);
    expect(log.read<int>('new_stock'), 51);
    expect(log.read<String>('reason'), 'Restock');
    expect(log.read<String>('note'), 'Delivery receipt 42');
    expect(log.read<int>('previous_cost'), 1250);
    expect(log.read<int>('new_cost'), 15000);

    session = cashier;
    await expectLater(
      inventory.restock(productId: tire.id!, quantity: 1),
      throwsA(isA<InventoryException>()),
    );
    await expectLater(
      StockRepository(
        db,
        () => session,
      ).restock(productId: tire.id!, quantity: 1),
      throwsA(isA<StockException>()),
    );
    await expectLater(
      inventory.undoRestock(restock.logId),
      throwsA(isA<InventoryException>()),
    );

    session = admin;
    final undo = await inventory.undoRestock(restock.logId);
    expect(undo.quantity, -5);
    expect(undo.stock, 46);
    final restored = (await inventory.list()).single;
    expect(restored.stock, 46);
    expect(restored.cost, 1250);
    final history = await inventory.stockHistory(tire.id!);
    expect(history.first.reason, 'Undo restock');
    expect(history.first.user, 'Admin');
    expect(history.first.previousStock, 51);
    expect(history.first.stock, 46);
    expect(
      await db.customSelect('SELECT id FROM stock_logs').get(),
      hasLength(3),
    );
    await expectLater(
      inventory.undoRestock(restock.logId),
      throwsA(isA<StockException>()),
    );

    await db.customStatement('UPDATE products SET stock = 99999 WHERE id = ?', [
      tire.id,
    ]);
    final atLimit = await inventory.restock(productId: tire.id!, quantity: 1);
    expect(atLimit.stock, StockRepository.maxStock);
    await expectLater(
      inventory.restock(productId: tire.id!, quantity: 1),
      throwsA(isA<StockException>()),
    );
    await expectLater(
      inventory.restock(productId: tire.id!, quantity: 100001),
      throwsA(isA<StockException>()),
    );
  });

  test(
    'inventory Excel stores pesos as numeric cells with formats and totals',
    () {
      final product = Product.fromFields([
        '=Formula guard',
        '001',
        'Engine',
        '42.00',
        '123.50',
        '2',
        '1',
      ]);
      final workbook = Excel.decodeBytes(exportInventoryWorkbook([product]));
      final sheet = workbook['Sheet1'];
      expect(sheet.rows[1][0]?.value, TextCellValue("'=Formula guard"));
      expect(sheet.rows[1][5]?.value, DoubleCellValue(123.5));
      expect(sheet.rows[1][5]?.cellStyle?.numberFormat.formatCode, '#,##0.00');
      expect(sheet.rows[1][6]?.value, IntCellValue(42));
      expect(sheet.rows[1][7]?.value, isA<FormulaCellValue>());
      expect(sheet.rows.last[5]?.value, isNull);
      expect(sheet.rows.last[7]?.value, isA<FormulaCellValue>());
      expect(sheet.rows[0][5]?.value, TextCellValue('Unit price (PHP)'));
    },
  );

  testWidgets(
    'inventory restock can add five units from the product card in two taps',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final setupRepository = InventoryRepository(db, () => admin, () {});
      final product = (await tester.runAsync(() async {
        await setupRepository.save(
          Product.fromFields([
            'Tire',
            'T-1',
            'Tires',
            '12.50',
            '20.00',
            '46',
            '50',
          ]),
          reason: 'Initial stock',
        );
        return (await setupRepository.list()).single;
      }))!;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sessionProvider.overrideWith(_RestockAdmin.new),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Center(
                  child: FilledButton(
                    onPressed: () => openQuickAddStock(context, ref, product),
                    child: const Text('Open quick restock'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open quick restock'));
      await tester
          .pumpAndSettle(const Duration(milliseconds: 50))
          .timeout(const Duration(seconds: 5));
      expect(find.text('Now: 46'), findsOneWidget);
      expect(find.text('46 → 51'), findsOneWidget);
      expect(find.text('Add 5 stock'), findsOneWidget);
      await tester.tap(find.text('Add 5 stock'));
      await tester
          .pumpAndSettle(const Duration(milliseconds: 50))
          .timeout(const Duration(seconds: 5));
      expect(
        (await tester.runAsync(() => setupRepository.list()))!.single.stock,
        51,
      );
      expect(find.text('Undo'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester
          .pumpAndSettle(const Duration(milliseconds: 50))
          .timeout(const Duration(seconds: 5));
      expect(
        (await tester.runAsync(() => setupRepository.list()))!.single.stock,
        46,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Excel preview preserves text barcodes and reports invalid row numbers',
    () {
      final workbook = Excel.createExcel();
      final sheet = workbook['Sheet1'];
      sheet.appendRow(inventoryColumns.map(TextCellValue.new).toList());
      sheet.appendRow([
        TextCellValue('Filter'),
        TextCellValue('001'),
        TextCellValue('Engine'),
        DoubleCellValue(12.55),
        IntCellValue(20),
        IntCellValue(4),
        IntCellValue(1),
      ]);
      sheet.appendRow([
        TextCellValue('Bad stock'),
        TextCellValue('002'),
        TextCellValue('Engine'),
        IntCellValue(12),
        IntCellValue(20),
        IntCellValue(-1),
        IntCellValue(1),
      ]);
      final rows = previewWorkbook(Uint8List.fromList(workbook.encode()!));
      expect(rows.first.product?.barcode, '001');
      expect(rows.first.product?.cost, 1255);
      expect(rows.last.number, 3);
      expect(rows.last.error, contains('Stock'));
    },
  );

  test(
    'Excel import upserts valid rows and logs each stock change once',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var session = admin;
      final inventory = InventoryRepository(db, () => session, () {});
      await inventory.save(
        Product.fromFields([
          'Original filter',
          '001',
          'Engine',
          '10',
          '20',
          '2',
          '1',
        ]),
        reason: 'Initial stock',
      );
      final existingId = (await inventory.list()).single.id;
      final workbook = Excel.createExcel();
      final sheet = workbook['Sheet1'];
      sheet.appendRow(inventoryColumns.map(TextCellValue.new).toList());
      for (final fields in [
        ['Updated filter', '001', 'Engine', '123.50', '24', '4', '1'],
        ['Duplicate filter', '001', 'Engine', '10', '20', '9', '1'],
        ['Bad belt', '002', 'Engine', '10', '20', '-1', '1'],
        ['New hose', '003', 'Engine', '8', '16', '3', '1'],
      ]) {
        sheet.appendRow(fields.map(TextCellValue.new).toList());
      }
      final preview = previewWorkbook(Uint8List.fromList(workbook.encode()!));
      expect(
        preview.where((row) => row.error != null).map((row) => row.number),
        [3, 4],
      );
      final valid = preview
          .map((row) => row.product)
          .whereType<Product>()
          .toList();
      session = cashier;
      await expectLater(
        inventory.importProducts(valid),
        throwsA(isA<InventoryException>()),
      );
      expect((await inventory.list()).single.stock, 2);
      session = admin;
      await inventory.importProducts(valid);
      await inventory.importProducts(valid);
      final products = {
        for (final item in await inventory.list()) item.barcode: item,
      };
      expect(products.keys, unorderedEquals(['001', '003']));
      expect(products['001']!.id, existingId);
      expect(products['001']!.cost, 12350);
      expect(products['001']!.stock, 4);
      final logs = await db
          .customSelect(
            "SELECT previous_stock, new_stock FROM stock_logs WHERE reason = 'Excel import' ORDER BY id",
          )
          .get();
      expect(logs.map((row) => row.data.values.toList()), [
        [2, 4],
        [0, 3],
      ]);
    },
  );
}

class _RestockAdmin extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
}
