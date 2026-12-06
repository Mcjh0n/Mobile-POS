import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

import '../config/store_template.dart';
import '../auth/pin_hash.dart';
import '../../features/cashier/domain/receipt.dart';

enum UserRole { admin, cashier }

const defaultShopName = 'My shop';

class AppDatabase extends GeneratedDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'motor_parts_pos'));

  @override
  int get schemaVersion => 15;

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
        await _seedDefaultCategories();
        await _createSalesReportingSchema();
        await _addProductArchiveFlag();
        await _addSecuritySchema();
        await _addRecoveryReminderSchema();
        await customStatement(
          'INSERT INTO users (name, role, pin_hash) VALUES (?, ?, ?)',
          ['Admin', UserRole.admin.name, hash],
        );
        await customStatement(
          'INSERT INTO settings (id, shop_name) VALUES (1, ?)',
          [defaultShopName],
        );
        await _addReceiptSnapshotSchema();
        await _addItemDiscounts();
        await _addExpenseSchema();
        await _addInventoryDisplaySettings();
        await _addLanguageAndTemplateSettings();
        await _addProductStockIndex();
      });
    },
    onUpgrade: (_, from, to) async {
      await transaction(() async {
        if (from < 2) await _createSalesReportingSchema();
        if (from < 3) await _addProductArchiveFlag();
        if (from < 4) await _addReceiptSnapshotSchema();
        if (from < 5) await _addStockLogMetadata();
        if (from < 6) await _addSaleItemCostSnapshots();
        if (from < 7) await _addCategorySchema();
        if (from < 8) await _addSecuritySchema();
        if (from < 9) {
          await _addRecoveryReminderSchema();
        }
        if (from < 10) await _resetAutoLockSettings();
        if (from < 11) await _addItemDiscounts();
        if (from < 12) await _addExpenseSchema();
        if (from < 13) await _addInventoryDisplaySettings();
        if (from < 14) await _addLanguageAndTemplateSettings();
        if (from < 15) await _addProductStockIndex();
      });
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _addItemDiscounts() async {
    for (final sql in [
      'ALTER TABLE settings ADD COLUMN item_discount_limit INTEGER NOT NULL DEFAULT 0 CHECK(item_discount_limit BETWEEN 0 AND 100)',
      'ALTER TABLE sales ADD COLUMN request_id TEXT',
      'ALTER TABLE sales ADD COLUMN request_payload TEXT',
      'CREATE UNIQUE INDEX sales_request ON sales(request_id)',
      'ALTER TABLE sale_items ADD COLUMN discount_centavos INTEGER NOT NULL DEFAULT 0',
      "ALTER TABLE sale_items ADD COLUMN discount_type TEXT NOT NULL DEFAULT 'none' CHECK(discount_type IN ('none','fixed','percent'))",
      'ALTER TABLE sale_items ADD COLUMN discount_percent REAL',
      'ALTER TABLE sale_items ADD COLUMN discount_reason TEXT',
      'ALTER TABLE sale_items ADD COLUMN line_net INTEGER',
      'ALTER TABLE sale_items ADD COLUMN cart_discount_share INTEGER',
      'UPDATE sale_items SET line_net = unit_price * quantity',
    ]) {
      await customStatement(sql);
    }
  }

  Future<void> _addInventoryDisplaySettings() async {
    for (final column in [
      'show_home_inventory_value',
      'inventory_value_expanded',
    ]) {
      await customStatement(
        'ALTER TABLE settings ADD COLUMN $column INTEGER NOT NULL '
        'DEFAULT 1 CHECK($column IN (0,1))',
      );
    }
  }

  Future<void> _addLanguageAndTemplateSettings() async {
    await customStatement(
      "ALTER TABLE settings ADD COLUMN language_code TEXT NOT NULL DEFAULT 'system'",
    );
    await customStatement(
      "ALTER TABLE settings ADD COLUMN store_template TEXT NOT NULL DEFAULT 'auto_motor_parts'",
    );
  }

  Future<void> _addProductStockIndex() async {
    final columns = await customSelect('PRAGMA table_info(products)').get();
    if (!columns.any((column) => column.read<String>('name') == 'stock')) {
      return;
    }
    await customStatement(
      'CREATE INDEX IF NOT EXISTS products_by_stock ON products(stock)',
    );
  }

  Future<void> _addExpenseSchema() async {
    await customStatement('''CREATE TABLE expense_categories (
      id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE,
      sort_order INTEGER NOT NULL DEFAULT 0,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)))''');
    const categories = [
      'Rent',
      'Electricity and Water',
      'Salary',
      'Transportation and Fuel',
      'Supplies',
      'Repairs',
      'Load and Internet',
      'Others',
    ];
    for (final (index, name) in categories.indexed) {
      await customStatement(
        'INSERT INTO expense_categories(name,sort_order) VALUES (?,?)',
        [name, index],
      );
    }
    await customStatement('''CREATE TABLE expenses (
      id INTEGER PRIMARY KEY, expense_date TEXT NOT NULL,
      amount_centavos INTEGER NOT NULL CHECK(amount_centavos > 0),
      category_id INTEGER NOT NULL REFERENCES expense_categories(id),
      note TEXT NOT NULL DEFAULT '' CHECK(length(note)<=200),
      created_by INTEGER NOT NULL REFERENCES users(id), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      voided_at TEXT, voided_by INTEGER REFERENCES users(id), void_reason TEXT,
      client_request_id TEXT NOT NULL UNIQUE)''');
    await customStatement(
      'CREATE INDEX expenses_by_date ON expenses(expense_date,id)',
    );
    await customStatement(
      'CREATE INDEX expenses_by_category ON expenses(category_id)',
    );
  }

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

  Future<void> _addCategorySchema() async {
    await customStatement('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
        is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1))
      )
    ''');
    await customStatement(
      'CREATE UNIQUE INDEX categories_name_unique ON categories (lower(trim(name)))',
    );
    await customStatement('''
      CREATE TABLE category_migration_log (
        id INTEGER PRIMARY KEY,
        from_category TEXT NOT NULL,
        to_category TEXT NOT NULL,
        product_count INTEGER NOT NULL CHECK (product_count >= 0),
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    await _seedDefaultCategories();
    await customStatement(
      'ALTER TABLE products ADD COLUMN category_id INTEGER REFERENCES categories(id)',
    );
    await customStatement(
      'CREATE INDEX products_by_category ON products (category_id)',
    );

    final oldCategories = await customSelect(
      'SELECT category, COUNT(*) AS product_count FROM products '
      'GROUP BY category COLLATE BINARY ORDER BY category COLLATE NOCASE',
    ).get();
    for (final row in oldCategories) {
      final original = row.read<String>('category');
      final target = canonicalCategoryName(original);
      var category = await _categoryByName(target);
      if (category == null) {
        await customStatement(
          'INSERT INTO categories (name, sort_order, is_active, is_default) '
          'VALUES (?, (SELECT COALESCE(MAX(sort_order), -1) + 1 FROM categories), 1, 0)',
          [target],
        );
        category = await _categoryByName(target);
      }
      final id = category!.read<int>('id');
      final categoryName = category.read<String>('name');
      await customStatement(
        'UPDATE products SET category_id = ?, category = ? WHERE category = ?',
        [id, categoryName, original],
      );
      await customStatement(
        'INSERT INTO category_migration_log '
        '(from_category, to_category, product_count) VALUES (?, ?, ?)',
        [original, categoryName, row.read<int>('product_count')],
      );
    }
  }

  Future<void> _addSecuritySchema() async {
    for (final (name, definition) in const [
      ('pin_expires_at', 'TEXT'),
      ('pin_reset_by', 'TEXT'),
      ('pin_reset_at', 'TEXT'),
      ('recovery_hash', 'TEXT'),
      (
        'recovery_saved',
        'INTEGER NOT NULL DEFAULT 0 CHECK (recovery_saved IN (0, 1))',
      ),
    ]) {
      await customStatement('ALTER TABLE users ADD COLUMN $name $definition');
    }
    await customStatement(
      'ALTER TABLE settings ADD COLUMN auto_lock_minutes INTEGER NOT NULL DEFAULT 0 '
      'CHECK (auto_lock_minutes IN (0, 5, 15, 30))',
    );
    await customStatement('''
      CREATE TABLE auth_lockouts (
        scope TEXT NOT NULL,
        subject_id INTEGER NOT NULL,
        failed_attempts INTEGER NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
        lock_level INTEGER NOT NULL DEFAULT 0 CHECK (lock_level >= 0),
        lock_until_wall_ms INTEGER NOT NULL DEFAULT 0,
        lock_until_elapsed_ms INTEGER NOT NULL DEFAULT 0,
        lock_duration_ms INTEGER NOT NULL DEFAULT 0,
        boot_id TEXT NOT NULL DEFAULT '',
        PRIMARY KEY (scope, subject_id)
      )
    ''');
    await customStatement('''
      CREATE TABLE audit_logs (
        id INTEGER PRIMARY KEY,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        actor_user_id INTEGER,
        actor_name TEXT NOT NULL,
        action TEXT NOT NULL,
        target TEXT NOT NULL DEFAULT '',
        details TEXT NOT NULL DEFAULT ''
      )
    ''');
    await customStatement(
      'CREATE INDEX audit_logs_by_time ON audit_logs (created_at DESC, id DESC)',
    );
    await customStatement(
      'CREATE INDEX audit_logs_by_actor_action ON audit_logs (actor_user_id, action)',
    );
  }

  Future<void> _addRecoveryReminderSchema() => customStatement(
    'ALTER TABLE users ADD COLUMN recovery_reminder_used INTEGER NOT NULL DEFAULT 0 '
    'CHECK (recovery_reminder_used IN (0, 1))',
  );

  Future<void> _resetAutoLockSettings() async {
    await customStatement('''
      CREATE TABLE settings_new (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        shop_name TEXT NOT NULL,
        address TEXT NOT NULL DEFAULT '',
        receipt_footer TEXT NOT NULL DEFAULT '',
        printer TEXT,
        auto_print INTEGER NOT NULL DEFAULT 0 CHECK (auto_print IN (0, 1)),
        auto_lock_minutes INTEGER NOT NULL DEFAULT 0
          CHECK (auto_lock_minutes IN (0, 5, 15, 30)),
        phone TEXT NOT NULL DEFAULT '',
        tin TEXT NOT NULL DEFAULT '',
        return_policy TEXT NOT NULL DEFAULT '',
        paper_width INTEGER NOT NULL DEFAULT 58,
        receipt_copies INTEGER NOT NULL DEFAULT 1,
        show_cashier INTEGER NOT NULL DEFAULT 1,
        show_customer INTEGER NOT NULL DEFAULT 1,
        show_barcode INTEGER NOT NULL DEFAULT 1,
        show_disclaimer INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await customStatement('''
      INSERT INTO settings_new (
        id, shop_name, address, receipt_footer, printer, auto_print,
        auto_lock_minutes, phone, tin, return_policy, paper_width,
        receipt_copies, show_cashier, show_customer, show_barcode,
        show_disclaimer
      )
      SELECT
        id, shop_name, address, receipt_footer, printer, auto_print,
        0, phone, tin, return_policy, paper_width, receipt_copies,
        show_cashier, show_customer, show_barcode, show_disclaimer
      FROM settings
    ''');
    await customStatement('DROP TABLE settings');
    await customStatement('ALTER TABLE settings_new RENAME TO settings');
  }

  Future<void> _seedDefaultCategories() async {
    for (final (index, name) in defaultProductCategories.indexed) {
      await customStatement(
        'INSERT OR IGNORE INTO categories '
        '(name, sort_order, is_active, is_default) VALUES (?, ?, 1, 1)',
        [name, index],
      );
    }
  }

  Future<QueryRow?> _categoryByName(String name) => customSelect(
    'SELECT id, name FROM categories WHERE lower(trim(name)) = lower(trim(?))',
    variables: [Variable(name)],
  ).getSingleOrNull();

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
  CREATE TABLE categories (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1))
  )
  ''',
  'CREATE UNIQUE INDEX categories_name_unique ON categories (lower(trim(name)))',
  '''
  CREATE TABLE category_migration_log (
    id INTEGER PRIMARY KEY,
    from_category TEXT NOT NULL,
    to_category TEXT NOT NULL,
    product_count INTEGER NOT NULL CHECK (product_count >= 0),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  )
  ''',
  '''
  CREATE TABLE products (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    barcode TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL,
    category_id INTEGER NOT NULL REFERENCES categories(id),
    cost INTEGER NOT NULL CHECK (cost >= 0),
    price INTEGER NOT NULL CHECK (price >= 0),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
    low_stock_level INTEGER NOT NULL DEFAULT 0 CHECK (low_stock_level >= 0)
  )
  ''',
  'CREATE INDEX products_by_category ON products (category_id)',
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

const defaultProductCategories = defaultMotorPartsCategories;

String canonicalCategoryName(String original) {
  final normalized = original.trim().toLowerCase();
  const aliases = {
    'transmission': 'Transmission and Drive',
    'drive': 'Transmission and Drive',
    'brake': 'Brakes',
    'tire': 'Tires and Wheels',
    'tires': 'Tires and Wheels',
    'wheel': 'Tires and Wheels',
    'wheels': 'Tires and Wheels',
    'electrical': 'Electrical and Battery',
    'battery': 'Electrical and Battery',
    'light': 'Lights and Bulbs',
    'lights': 'Lights and Bulbs',
    'bulb': 'Lights and Bulbs',
    'bulbs': 'Lights and Bulbs',
    'filter': 'Filters',
    'oil': 'Oils and Lubricants',
    'lubricant': 'Oils and Lubricants',
    'lubricants': 'Oils and Lubricants',
    'body': 'Body and Frame',
    'frame': 'Body and Frame',
    'cable': 'Cables and Controls',
    'control': 'Cables and Controls',
    'controls': 'Cables and Controls',
    'accessory': 'Accessories',
    'tool': 'Tools',
    'other': 'Others',
  };
  if (aliases[normalized] case final canonical?) return canonical;
  for (final category in defaultProductCategories) {
    if (category.toLowerCase() == normalized) return category;
  }
  return normalized.isEmpty ? 'Others' : original.trim();
}
