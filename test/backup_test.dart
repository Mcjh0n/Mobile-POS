import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/pin_hash.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/backup/data/backup_repository.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';

void main() {
  test(
    'admin can manage cashier accounts and restore a complete SQLite snapshot',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'pos-restore-test',
      );
      addTearDown(() => directory.delete(recursive: true));
      final db = AppDatabase(
        NativeDatabase.createInBackground(
          File('${directory.path}/live.sqlite'),
        ),
      );
      addTearDown(db.close);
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
      var session = admin;
      final settings = SettingsRepository(db, () => session, () {});
      final backup = BackupRepository(
        db,
        () => session,
        temporaryDirectory: () async => directory,
      );
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      await settings.saveShop((
        name: 'Parts Shop',
        address: 'Manila',
        phone: '',
        tin: '',
      ));
      await settings.addCashier('Ana', '4852');
      final account = (await settings.cashiers()).single;
      await settings.renameCashier(account.id, 'Ana Cruz');
      final temporaryPin = await settings.resetPin(account.id, '2468');
      final row = await db
          .customSelect(
            'SELECT pin_hash, must_change_pin FROM users WHERE id = 2',
          )
          .getSingle();
      expect(row.read<String>('pin_hash'), isNot('7890'));
      expect(
        PinHash.matches(temporaryPin, row.read<String>('pin_hash')),
        isTrue,
      );
      expect(row.read<int>('must_change_pin'), 1);
      await db.customStatement(
        "INSERT INTO products (name, barcode, category, category_id, cost, price, stock) "
        "VALUES ('Filter', '001', 'Engine', (SELECT id FROM categories WHERE name = 'Engine'), 700, 1000, 2)",
      );
      await db.customStatement(
        'INSERT INTO sales (user_id, total, cash_received, change) VALUES (2, 1000, 1000, 0)',
      );
      await db.customStatement(
        "INSERT INTO sale_items (sale_id, product_id, product_name, quantity, unit_price) VALUES (1, 1, 'Filter', 1, 1000)",
      );
      await db.customStatement(
        "INSERT INTO stock_logs (user_id, product_id, product_name, previous_stock, new_stock, reason) VALUES (2, 1, 'Filter', 3, 2, 'Sale #1')",
      );
      await db.customStatement(
        'INSERT INTO expenses(expense_date,amount_centavos,category_id,note,created_by,client_request_id) '
        'VALUES(?,?,?,?,?,?)',
        [
          DateTime.now().toUtc().toIso8601String(),
          25000,
          (await db
                  .customSelect(
                    "SELECT id FROM expense_categories WHERE name='Supplies'",
                  )
                  .getSingle())
              .read<int>('id'),
          'ice',
          2,
          'backup-expense-1',
        ],
      );

      final snapshot = await backup.createBackup();
      session = cashier;
      expect(() => backup.createBackup(), throwsA(isA<BackupException>()));
      expect(
        () => backup.restore(snapshot, '2468'),
        throwsA(isA<BackupException>()),
      );
      await expectLater(settings.cashiers(), throwsA(isA<SettingsException>()));
      await expectLater(
        settings.resetPin(2, '9999'),
        throwsA(isA<SettingsException>()),
      );
      session = admin;
      await settings.deactivateCashier(2);
      expect((await settings.cashiers()).single.active, isFalse);
      for (final table in [
        'stock_logs',
        'sale_items',
        'sales',
        'products',
        'expenses',
      ]) {
        await db.customStatement('DELETE FROM $table');
      }
      await settings.saveShop((
        name: 'Changed',
        address: '',
        phone: '',
        tin: '',
      ));

      await expectLater(
        backup.restore(snapshot, '9999'),
        throwsA(isA<BackupException>()),
      );
      await expectLater(
        backup.restore(Uint8List.fromList([1, 2, 3]), '2468'),
        throwsA(isA<BackupException>()),
      );
      expect((await settings.shopInfo()).name, 'Changed');

      await backup.restore(snapshot, '2468');
      expect((await settings.shopInfo()).name, 'Parts Shop');
      final restored = (await settings.cashiers()).single;
      expect(restored.name, 'Ana Cruz');
      expect(restored.active, isTrue);
      for (final table in [
        'stock_logs',
        'sale_items',
        'sales',
        'products',
        'expenses',
      ]) {
        final restored = await db
            .customSelect('SELECT COUNT(*) AS count FROM $table')
            .getSingle();
        expect(restored.read<int>('count'), 1, reason: table);
      }
      final expense = await db
          .customSelect('SELECT amount_centavos,note FROM expenses')
          .getSingle();
      expect(expense.read<int>('amount_centavos'), 25000);
      expect(expense.read<String>('note'), 'ice');
    },
  );
}
