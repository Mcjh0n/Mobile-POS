import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/backup/data/backup_repository.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  for (var version = 1; version <= 11; version++) {
    test('restore schema $version with original sale prices and zero item discount', () async {
      final dir = await Directory.systemTemp.createTemp('pos-schema-');
      addTearDown(() => dir.delete(recursive: true));
      final db = AppDatabase(NativeDatabase(File('${dir.path}/live.db')));
      addTearDown(db.close);
      await db.customStatement('UPDATE users SET must_change_pin=0');
      final hash =
          (await db.customSelect('SELECT pin_hash FROM users').getSingle())
              .read<String>('pin_hash');
      final file = File('${dir.path}/source.db');
      final legacy = sqlite.sqlite3.open(file.path);
      const originalSnapshot =
          '{"id":1,"createdAt":"2020-01-01","cashier":"Owner","shopName":"Old","address":"","footer":"","items":[{"name":"Pad","price":8000,"quantity":1}],"total":7900,"discount":100,"cash":8000}';
      try {
        legacy.execute(
          await File('test/fixtures/schemas/v$version.sql').readAsString(),
        );
        legacy.execute(
          "INSERT INTO users(id,name,role,pin_hash,must_change_pin) VALUES(1,'Owner','admin',?,0)",
          [hash],
        );
        legacy.execute("INSERT INTO settings(id,shop_name) VALUES(1,'Old')");
        if (version >= 7) {
          legacy.execute("INSERT INTO categories(id,name) VALUES(1,'Engine')");
        }
        final categoryColumn = version >= 7 ? ',category_id' : '';
        final categoryValue = version >= 7 ? ',1' : '';
        legacy.execute(
          "INSERT INTO products(id,name,barcode,category,cost,price,stock$categoryColumn) VALUES(1,'Pad','001','Engine',5000,9000,4$categoryValue)",
        );
        legacy.execute(
          'INSERT INTO sales(id,user_id,total,discount,cash_received,change) VALUES(1,1,7900,100,8000,100)',
        );
        legacy.execute(
          "INSERT INTO sale_items(id,sale_id,product_id,product_name,quantity,unit_price) VALUES(1,1,1,'Pad',1,8000)",
        );
        if (version >= 11) {
          legacy.execute(
            'UPDATE sale_items SET line_net = unit_price * quantity',
          );
        }
        if (version >= 4) {
          legacy.execute('UPDATE sales SET receipt_snapshot=?', [
            originalSnapshot,
          ]);
        }
      } finally {
        legacy.close();
      }
      const admin = Session(
        user: LoginUser(1, 'Owner'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      await BackupRepository(
        db,
        () => admin,
        temporaryDirectory: () async => dir,
      ).restore(await file.readAsBytes(), '1234');
      final line = await db
          .customSelect('SELECT * FROM sale_items')
          .getSingle();
      expect(line.read<int>('discount_centavos'), 0);
      expect(line.read<String>('discount_type'), 'none');
      expect(line.read<int>('line_net'), 8000);
      final encoded =
          (await db
                  .customSelect('SELECT receipt_snapshot FROM sales')
                  .getSingle())
              .read<String>('receipt_snapshot');
      if (version >= 4) expect(encoded, originalSnapshot);
      final receipt = Receipt.decode(encoded);
      expect(receipt.total, 7900);
      expect(receipt.discountText(0), isNull);
      expect(receipt.items.single.price, 8000);
    });
  }
}
