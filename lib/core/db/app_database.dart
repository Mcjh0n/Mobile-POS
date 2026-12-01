import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

import '../auth/pin_hash.dart';
import '../../features/cashier/domain/receipt.dart';

enum UserRole { admin, cashier }

const defaultShopName = 'Motor Parts POS';

class AppDatabase extends GeneratedDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'motor_parts_pos'));

  @override
  int get schemaVersion => 6;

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
        await _addReceiptSnapshotSchema();
      });
    },
    onUpgrade: (_, from, to) async {
      await transaction(() async {
        if (from < 2) await _createSalesReportingSchema();
        if (from < 3) await _addProductArchiveFlag();
        if (from < 4) await _addReceiptSnapshotSchema();
        if (from < 5) await _addStockLogMetadata();
        if (from < 6) await _addSaleItemCostSnapshots();
      });
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _addProductArchiveFlag() => customStatement(
    'ALTER TABLE products ADD COLUMN archived INTEGER NOT NULL DEFAULT 0 CHECK (archived IN (0, 1))',
  );

  Future<void> _addStockLogMetadata() async {
    await customStatement(
      "ALTER TABLE stock_logs ADD COLUMN note TEXT NOT NULL DEFAULT ''",
    );
    await customStatement(
      'ALTER TABLE stock_logs ADD COLUMN reversed_log_id INTEGER REFERENCES stock_logs(id)',
    );
    await customStatement(
      'ALTER TABLE stock_logs ADD COLUMN previous_cost INTEGER',
    );
    await customStatement('ALTER TABLE stock_logs ADD COLUMN new_cost INTEGER');
    await customStatement(
      'CREATE UNIQUE INDEX stock_logs_reversal ON stock_logs (reversed_log_id) '
      'WHERE reversed_log_id IS NOT NULL',
    );
  }

  Future<void> _addSaleItemCostSnapshots() async {
    await customStatement(
      'ALTER TABLE sale_items ADD COLUMN unit_cost INTEGER',
    );
    await customStatement(
      'ALTER TABLE sale_items ADD COLUMN is_cost_estimated INTEGER NOT NULL DEFAULT 0 '
      'CHECK (is_cost_estimated IN (0, 1))',
    );
    await customStatement(
      'UPDATE sale_items SET unit_cost = (SELECT CASE WHEN p.cost > 0 THEN p.cost '
      'ELSE NULL END FROM products p WHERE p.id = sale_items.product_id), '
      'is_cost_estimated = 1',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS sale_items_by_product_sale ON sale_items (product_id, sale_id)',
    );
  }

  Future<void> _addReceiptSnapshotSchema() async {
    await customStatement('ALTER TABLE sales ADD COLUMN receipt_snapshot TEXT');
    for (final (name, declaration) in const [
      ('phone', "TEXT NOT NULL DEFAULT ''"),
      ('tin', "TEXT NOT NULL DEFAULT ''"),
      ('return_policy', "TEXT NOT NULL DEFAULT ''"),
      ('paper_width', 'INTEGER NOT NULL DEFAULT 58'),
      ('receipt_copies', 'INTEGER NOT NULL DEFAULT 1'),
      ('show_cashier', 'INTEGER NOT NULL DEFAULT 1'),
      ('show_customer', 'INTEGER NOT NULL DEFAULT 1'),
      ('show_barcode', 'INTEGER NOT NULL DEFAULT 1'),
      ('show_disclaimer', 'INTEGER NOT NULL DEFAULT 0'),
    ]) {
      await customStatement(
        'ALTER TABLE settings ADD COLUMN $name $declaration',
      );
    }
    await customStatement(
      "UPDATE settings SET receipt_footer = 'Salamat po! Balik po kayo!' "
      "WHERE receipt_footer = ''",
    );
    await customStatement('CREATE INDEX products_by_name ON products (name)');
    await customStatement(
      'CREATE INDEX products_by_barcode ON products (barcode)',
    );

    final sales = await customSelect(
      'SELECT s.id, s.created_at, s.total, s.discount, s.cash_received, '
      'u.name AS cashier FROM sales s JOIN users u ON u.id = s.user_id '
      'WHERE s.receipt_snapshot IS NULL ORDER BY s.id',
    ).get();
    final settings = await customSelect(
      'SELECT shop_name, address, receipt_footer, phone, tin, return_policy, '
      'paper_width, receipt_copies, show_cashier, show_customer, show_barcode, '
      'show_disclaimer FROM settings WHERE id = 1',
    ).getSingle();
    for (final sale in sales) {
      final rows = await customSelect(
        'SELECT product_name, unit_price, quantity FROM sale_items '
        'WHERE sale_id = ? ORDER BY id',
        variables: [Variable(sale.read<int>('id'))],
      ).get();
      final receipt = Receipt(
        id: sale.read<int>('id'),
        createdAt: DateTime.parse('${sale.read<String>('created_at')}Z')
            .toLocal(),
        cashier: sale.read<String>('cashier'),
        shopName: settings.read<String>('shop_name'),
        address: settings.read<String>('address'),
        footer: settings.read<String>('receipt_footer'),
        phone: settings.read<String>('phone'),
        tin: settings.read<String>('tin'),
        returnPolicy: settings.read<String>('return_policy'),
        paperWidth: settings.read<int>('paper_width'),
        copies: settings.read<int>('receipt_copies'),
        showCashier: settings.read<int>('show_cashier') == 1,
        showCustomer: settings.read<int>('show_customer') == 1,
        showBarcode: settings.read<int>('show_barcode') == 1,
        showDisclaimer: settings.read<int>('show_disclaimer') == 1,
        items: [
          for (final row in rows)
            (
              name: row.read<String>('product_name'),
              price: row.read<int>('unit_price'),
              quantity: row.read<int>('quantity'),
            ),
        ],
        total: sale.read<int>('total'),
        discount: sale.read<int>('discount'),
        cash: sale.read<int>('cash_received'),
      );
      await customStatement(
        'UPDATE sales SET receipt_snapshot = ? WHERE id = ?',
        [receipt.encode(), receipt.id],
      );
    }
  }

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
    await customStatement(
      'CREATE INDEX sale_items_by_product_sale ON sale_items (product_id, sale_id)',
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
    unit_price INTEGER NOT NULL CHECK (unit_price >= 0),
    unit_cost INTEGER CHECK (unit_cost IS NULL OR unit_cost >= 0),
    is_cost_estimated INTEGER NOT NULL DEFAULT 0 CHECK (is_cost_estimated IN (0, 1))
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
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note TEXT NOT NULL DEFAULT '',
    reversed_log_id INTEGER REFERENCES stock_logs(id),
    previous_cost INTEGER,
    new_cost INTEGER
  )
  ''',
  'CREATE UNIQUE INDEX stock_logs_reversal ON stock_logs (reversed_log_id) WHERE reversed_log_id IS NOT NULL',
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
