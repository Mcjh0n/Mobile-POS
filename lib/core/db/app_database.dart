import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

import '../auth/pin_hash.dart';

enum UserRole { admin, cashier }

const defaultShopName = 'Motor Parts POS';

class AppDatabase extends GeneratedDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'motor_parts_pos'));

  @override
  int get schemaVersion => 3;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      final hash = await compute(PinHash.create, '1234');
      await transaction(() async {
        for (final statement in _schema) {
          await customStatement(statement);
        }
        await _createSalesReportingSchema();
        await _addProductArchiveFlag();
        await customStatement(
          'INSERT INTO users (name, role, pin_hash) VALUES (?, ?, ?)',
          ['Admin', UserRole.admin.name, hash],
        );
        await customStatement(
          'INSERT INTO settings (id, shop_name) VALUES (1, ?)',
          [defaultShopName],
        );
      });
    },
    onUpgrade: (_, from, to) async {
      await transaction(() async {
        if (from < 2) await _createSalesReportingSchema();
        if (from < 3) await _addProductArchiveFlag();
      });
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _addProductArchiveFlag() => customStatement(
    'ALTER TABLE products ADD COLUMN archived INTEGER NOT NULL DEFAULT 0 CHECK (archived IN (0, 1))',
  );

  Future<void> _createSalesReportingSchema() async {
    await customStatement('''
      CREATE TABLE sale_reversals (
        sale_id INTEGER PRIMARY KEY REFERENCES sales (id),
        admin_id INTEGER NOT NULL REFERENCES users (id),
        kind TEXT NOT NULL CHECK (kind IN ('voided', 'refunded')),
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    await customStatement('CREATE INDEX sales_by_date ON sales (created_at)');
    await customStatement(
      'CREATE INDEX sale_items_by_sale ON sale_items (sale_id)',
    );
  }
}

// Money columns use integer centavos. Items retain their sale-time name and
// price, even if the original inventory record is later changed or deleted.
const _schema = [
  '''
  CREATE TABLE users (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('admin', 'cashier')),
    pin_hash TEXT NOT NULL,
    must_change_pin INTEGER NOT NULL DEFAULT 1 CHECK (must_change_pin IN (0, 1)),
    active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1))
  )
  ''',
  '''
  CREATE TABLE products (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    barcode TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL,
    cost INTEGER NOT NULL CHECK (cost >= 0),
    price INTEGER NOT NULL CHECK (price >= 0),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
    low_stock_level INTEGER NOT NULL DEFAULT 0 CHECK (low_stock_level >= 0)
  )
  ''',
  '''
  CREATE TABLE sales (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users (id),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total INTEGER NOT NULL CHECK (total >= 0),
    discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0),
    cash_received INTEGER NOT NULL CHECK (cash_received >= 0),
    change INTEGER NOT NULL CHECK (change >= 0)
  )
  ''',
  '''
  CREATE TABLE sale_items (
    id INTEGER PRIMARY KEY,
    sale_id INTEGER NOT NULL REFERENCES sales (id),
    product_id INTEGER REFERENCES products (id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price INTEGER NOT NULL CHECK (unit_price >= 0)
  )
  ''',
  '''
  CREATE TABLE stock_logs (
    id INTEGER PRIMARY KEY,
    product_id INTEGER REFERENCES products (id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    user_id INTEGER NOT NULL REFERENCES users (id),
    previous_stock INTEGER NOT NULL CHECK (previous_stock >= 0),
    new_stock INTEGER NOT NULL CHECK (new_stock >= 0),
    reason TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  )
  ''',
  '''
  CREATE TABLE settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    shop_name TEXT NOT NULL,
    address TEXT NOT NULL DEFAULT '',
    receipt_footer TEXT NOT NULL DEFAULT '',
    printer TEXT,
    auto_print INTEGER NOT NULL DEFAULT 0 CHECK (auto_print IN (0, 1))
  )
  ''',
];
