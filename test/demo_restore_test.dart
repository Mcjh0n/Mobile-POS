import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/backup/data/backup_repository.dart';

void main() {
  test('release app restores the bundled demo products and sales', () async {
    final dir = await Directory.systemTemp.createTemp('demo-restore');
    addTearDown(() => dir.delete(recursive: true));
    final db = AppDatabase(NativeDatabase(File('${dir.path}/live.sqlite')));
    addTearDown(db.close);
    const admin = Session(
      user: LoginUser(1, 'Admin'),
      role: UserRole.admin,
      mustChangePin: false,
    );
    await db.customStatement(
      'UPDATE users SET must_change_pin = 0 WHERE id = 1',
    );
    final repository = BackupRepository(
      db,
      () => admin,
      temporaryDirectory: () async => dir,
    );
    await repository.restore(
      await File('sample_data/jrt_sales_demo.sqlite').readAsBytes(),
      '1234',
    );
    for (final table in ['products', 'sales']) {
      final row = await db
          .customSelect('SELECT COUNT(*) AS n FROM $table')
          .getSingle();
      expect(row.read<int>('n'), 30);
    }
  });
}
