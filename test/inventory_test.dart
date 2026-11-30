import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/inventory/data/excel_inventory.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';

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
        ['Updated filter', '001', 'Engine', '12.55', '24', '4', '1'],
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
      expect(products['001']!.cost, 1255);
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
