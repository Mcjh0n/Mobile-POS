import 'dart:io';

import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/pin_hash.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';

void main() {
  test(
    'existing sales survive migration and reports match checkout and refunds',
    () async {
      final directory = await Directory.systemTemp.createTemp('pos-sales-test');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/pos.sqlite');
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
      var session = cashier;
      final original = AppDatabase(NativeDatabase(file));
      final checkout = CheckoutRepository(original, () => session, () {});
      final day = DateTime(2026, 11, 30, 12);
      final utc = day.toUtc().toString().substring(0, 19);
      final earlier = DateTime(
        2026,
        11,
        29,
        12,
      ).toUtc().toString().substring(0, 19);
      try {
        await original.customStatement(
          'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
          [PinHash.create('2468')],
        );
        await original.customStatement(
          "INSERT INTO users (name, role, pin_hash, must_change_pin) VALUES ('Cashier', 'cashier', ?, 0)",
          [PinHash.create('8642')],
        );
        await original.customStatement(
          "INSERT INTO products (name, barcode, category, category_id, cost, price, stock) "
          "VALUES ('Filter', '001', 'Engine', (SELECT id FROM categories WHERE name = 'Engine'), 800, 2000, 5)",
        );
        await checkout.checkout(
          [(id: 1, barcode: '001', price: 2000, quantity: 2)],
          discount: 0,
          cash: 5000,
        );
        await checkout.checkout(
          [(id: 1, barcode: '001', price: 2000, quantity: 1)],
          discount: 0,
          cash: 2000,
        );
        await original.customStatement(
          'UPDATE sales SET created_at = ? WHERE id = 1',
          [utc],
        );
        await original.customStatement(
          'UPDATE sales SET created_at = ? WHERE id = 2',
          [earlier],
        );
        for (final statement in [
          'DROP TABLE expenses',
          'DROP TABLE expense_categories',
          'DROP INDEX sales_request',
          'ALTER TABLE sales DROP COLUMN request_id',
          'ALTER TABLE sales DROP COLUMN request_payload',
          'ALTER TABLE settings DROP COLUMN item_discount_limit',
          for (final name in [
            'discount_centavos',
            'discount_type',
            'discount_percent',
            'discount_reason',
            'line_net',
            'cart_discount_share',
          ])
            'ALTER TABLE sale_items DROP COLUMN $name',
          'DROP INDEX sale_items_by_product_sale',
          'ALTER TABLE sale_items DROP COLUMN is_cost_estimated',
          'ALTER TABLE sale_items DROP COLUMN unit_cost',
          'DROP INDEX stock_logs_reversal',
          'ALTER TABLE stock_logs DROP COLUMN note',
          'ALTER TABLE stock_logs DROP COLUMN reversed_log_id',
          'ALTER TABLE stock_logs DROP COLUMN previous_cost',
          'ALTER TABLE stock_logs DROP COLUMN new_cost',
          'DROP INDEX products_by_name',
          'DROP INDEX products_by_barcode',
          'DROP INDEX products_by_category',
          'ALTER TABLE products DROP COLUMN category_id',
          'DROP TABLE category_migration_log',
          'DROP TABLE categories',
          'DROP TABLE sale_reversals',
          'DROP INDEX sales_by_date',
          'DROP INDEX sale_items_by_sale',
          "UPDATE settings SET shop_name = 'Motor Parts POS'",
          'ALTER TABLE settings DROP COLUMN language_code',
          'ALTER TABLE settings DROP COLUMN store_template',
          'PRAGMA user_version = 1',
          'ALTER TABLE sales DROP COLUMN receipt_snapshot',
          'ALTER TABLE settings DROP COLUMN phone',
          'ALTER TABLE settings DROP COLUMN tin',
          'ALTER TABLE settings DROP COLUMN return_policy',
          'ALTER TABLE settings DROP COLUMN paper_width',
          'ALTER TABLE settings DROP COLUMN receipt_copies',
          'ALTER TABLE settings DROP COLUMN show_cashier',
          'ALTER TABLE settings DROP COLUMN show_customer',
          'ALTER TABLE settings DROP COLUMN show_barcode',
          'ALTER TABLE settings DROP COLUMN show_disclaimer',
          'ALTER TABLE settings DROP COLUMN auto_lock_minutes',
          'ALTER TABLE products DROP COLUMN archived',
          'ALTER TABLE users DROP COLUMN pin_expires_at',
          'ALTER TABLE users DROP COLUMN pin_reset_by',
          'ALTER TABLE users DROP COLUMN pin_reset_at',
          'ALTER TABLE users DROP COLUMN recovery_hash',
          'ALTER TABLE users DROP COLUMN recovery_saved',
          'ALTER TABLE users DROP COLUMN recovery_reminder_used',
          'DROP TABLE auth_lockouts',
          'DROP TABLE audit_logs',
        ]) {
          await original.customStatement(statement);
        }
      } finally {
        await original.close();
      }

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final settings = await db
          .customSelect(
            'SELECT shop_name, auto_lock_minutes, language_code, store_template '
            'FROM settings WHERE id = 1',
          )
          .getSingle();
      expect(settings.read<String>('shop_name'), 'Motor Parts POS');
      expect(settings.read<int>('auto_lock_minutes'), 0);
      expect(settings.read<String>('language_code'), 'system');
      expect(settings.read<String>('store_template'), 'auto_motor_parts');
      var updates = 0;
      final sales = SalesRepository(db, () => session, () => updates++);
      session = admin;
      final daily = await sales.report(SalesPeriod.daily, now: day);
      expect(daily.total, 4000);
      expect(daily.count, 1);
      expect(daily.transactions.single.id, 1);
      expect(daily.buckets.map((bucket) => bucket.total), [
        0,
        0,
        0,
        0,
        0,
        2000,
        4000,
      ]);
      expect((await sales.report(SalesPeriod.weekly, now: day)).total, 4000);
      expect((await sales.report(SalesPeriod.monthly, now: day)).total, 6000);
      expect((await sales.report(SalesPeriod.total, now: day)).count, 2);
      expect((await sales.detail(1)).receipt.items.single.name, 'Filter');
      expect((await sales.detail(1)).receipt.change, 1000);
      final migratedCost = await db
          .customSelect(
            'SELECT unit_cost, is_cost_estimated FROM sale_items WHERE sale_id = 1',
          )
          .getSingle();
      expect(migratedCost.read<int>('unit_cost'), 800);
      expect(migratedCost.read<int>('is_cost_estimated'), 1);

      session = cashier;
      await expectLater(
        sales.exportExcel(SalesPeriod.total),
        throwsA(isA<SalesException>()),
      );
      await expectLater(
        sales.reverse(1, SaleReversal.refunded, '2468'),
        throwsA(isA<SalesException>()),
      );
      session = admin;
      expect((await sales.detail(1)).adminProfit?.cost, 1600);
      expect((await sales.detail(1)).adminProfit?.profit, 2400);
      await expectLater(
        sales.reverse(1, SaleReversal.refunded, '8642'),
        throwsA(isA<SalesException>()),
      );
      expect(updates, 0);
      expect((await sales.receiptForReprint(1)).id, 1);

      await db.customStatement("""
        CREATE TRIGGER reject_reversal BEFORE INSERT ON sale_reversals
        BEGIN
          SELECT RAISE(ABORT, 'test rollback');
        END
      """);
      await expectLater(
        sales.reverse(1, SaleReversal.refunded, '2468'),
        throwsException,
      );
      expect(updates, 0);
      expect(
        (await db
                .customSelect('SELECT stock FROM products WHERE id = 1')
                .getSingle())
            .read<int>('stock'),
        2,
      );
      expect((await sales.detail(1)).sale.reversal, isNull);
      await db.customStatement('DROP TRIGGER reject_reversal');

      await sales.reverse(1, SaleReversal.refunded, '2468');
      expect(updates, 1);
      await expectLater(
        sales.reverse(1, SaleReversal.voided, '2468'),
        throwsA(isA<SalesException>()),
      );
      final report = await sales.report(SalesPeriod.total, now: day);
      expect(report.total, 2000);
      expect(report.count, 1);
      expect(report.transactions.first.reversal, SaleReversal.refunded);
      final stock = await db
          .customSelect('SELECT stock FROM products WHERE id = 1')
          .getSingle();
      expect(stock.read<int>('stock'), 4);
      final log = await db
          .customSelect(
            'SELECT user_id, previous_stock, new_stock, reason FROM stock_logs ORDER BY id DESC LIMIT 1',
          )
          .getSingle();
      expect(log.data.values, [1, 2, 4, 'Refunded sale #1']);

      final excel = Excel.decodeBytes(
        await sales.exportExcel(SalesPeriod.total),
      );
      expect(excel.tables.keys, containsAll(['Summary', 'Transactions']));
      expect(excel['Summary'].rows[1][1]?.value, IntCellValue(20));
      expect(
        excel['Summary'].rows[1][1]?.cellStyle?.numberFormat.formatCode,
        '#,##0.00',
      );
      expect(excel['Transactions'].rows[1][1]?.value, isA<DateTimeCellValue>());
      expect(
        excel['Transactions'].rows.last[4]?.value,
        isA<FormulaCellValue>(),
      );
      expect(
        excel['Transactions'].rows[1][8]?.value,
        TextCellValue('Refunded'),
      );
    },
  );
}
