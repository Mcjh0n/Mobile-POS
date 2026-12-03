-- Fresh install at da62612
PRAGMA user_version = 11;
CREATE TABLE users (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('admin', 'cashier')),
    pin_hash TEXT NOT NULL,
    must_change_pin INTEGER NOT NULL DEFAULT 1 CHECK (must_change_pin IN (0, 1)),
    active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1))
  , pin_expires_at TEXT, pin_reset_by TEXT, pin_reset_at TEXT, recovery_hash TEXT, recovery_saved INTEGER NOT NULL DEFAULT 0 CHECK (recovery_saved IN (0, 1)), recovery_reminder_used INTEGER NOT NULL DEFAULT 0 CHECK (recovery_reminder_used IN (0, 1)));
CREATE TABLE categories (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1))
  );
CREATE UNIQUE INDEX categories_name_unique ON categories (lower(trim(name)));
CREATE TABLE category_migration_log (
    id INTEGER PRIMARY KEY,
    from_category TEXT NOT NULL,
    to_category TEXT NOT NULL,
    product_count INTEGER NOT NULL CHECK (product_count >= 0),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  );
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
  , archived INTEGER NOT NULL DEFAULT 0 CHECK (archived IN (0, 1)));
CREATE INDEX products_by_category ON products (category_id);
CREATE TABLE sales (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users (id),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total INTEGER NOT NULL CHECK (total >= 0),
    discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0),
    cash_received INTEGER NOT NULL CHECK (cash_received >= 0),
    change INTEGER NOT NULL CHECK (change >= 0)
  , receipt_snapshot TEXT);
CREATE TABLE sale_items (
    id INTEGER PRIMARY KEY,
    sale_id INTEGER NOT NULL REFERENCES sales (id),
    product_id INTEGER REFERENCES products (id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price INTEGER NOT NULL CHECK (unit_price >= 0),
    unit_cost INTEGER CHECK (unit_cost IS NULL OR unit_cost >= 0),
    is_cost_estimated INTEGER NOT NULL DEFAULT 0 CHECK (is_cost_estimated IN (0, 1))
  );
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
  );
CREATE UNIQUE INDEX stock_logs_reversal ON stock_logs (reversed_log_id) WHERE reversed_log_id IS NOT NULL;
CREATE TABLE settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    shop_name TEXT NOT NULL,
    address TEXT NOT NULL DEFAULT '',
    receipt_footer TEXT NOT NULL DEFAULT '',
    printer TEXT,
    auto_print INTEGER NOT NULL DEFAULT 0 CHECK (auto_print IN (0, 1))
  , auto_lock_minutes INTEGER NOT NULL DEFAULT 0 CHECK (auto_lock_minutes IN (0, 5, 15, 30)), phone TEXT NOT NULL DEFAULT '', tin TEXT NOT NULL DEFAULT '', return_policy TEXT NOT NULL DEFAULT '', paper_width INTEGER NOT NULL DEFAULT 58, receipt_copies INTEGER NOT NULL DEFAULT 1, show_cashier INTEGER NOT NULL DEFAULT 1, show_customer INTEGER NOT NULL DEFAULT 1, show_barcode INTEGER NOT NULL DEFAULT 1, show_disclaimer INTEGER NOT NULL DEFAULT 0);
CREATE TABLE sale_reversals (
        sale_id INTEGER PRIMARY KEY REFERENCES sales (id),
        admin_id INTEGER NOT NULL REFERENCES users (id),
        kind TEXT NOT NULL CHECK (kind IN ('voided', 'refunded')),
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      );
CREATE INDEX sales_by_date ON sales (created_at);
CREATE INDEX sale_items_by_sale ON sale_items (sale_id);
CREATE INDEX sale_items_by_product_sale ON sale_items (product_id, sale_id);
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
      );
CREATE TABLE audit_logs (
        id INTEGER PRIMARY KEY,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        actor_user_id INTEGER,
        actor_name TEXT NOT NULL,
        action TEXT NOT NULL,
        target TEXT NOT NULL DEFAULT '',
        details TEXT NOT NULL DEFAULT ''
      );
CREATE INDEX audit_logs_by_time ON audit_logs (created_at DESC, id DESC);
CREATE INDEX audit_logs_by_actor_action ON audit_logs (actor_user_id, action);
CREATE INDEX products_by_name ON products (name);
CREATE INDEX products_by_barcode ON products (barcode);

ALTER TABLE settings ADD COLUMN item_discount_limit INTEGER NOT NULL DEFAULT 0 CHECK(item_discount_limit BETWEEN 0 AND 100);
ALTER TABLE sales ADD COLUMN request_id TEXT;
ALTER TABLE sales ADD COLUMN request_payload TEXT;
CREATE UNIQUE INDEX sales_request ON sales(request_id);
ALTER TABLE sale_items ADD COLUMN discount_centavos INTEGER NOT NULL DEFAULT 0;
ALTER TABLE sale_items ADD COLUMN discount_type TEXT NOT NULL DEFAULT 'none' CHECK(discount_type IN ('none','fixed','percent'));
ALTER TABLE sale_items ADD COLUMN discount_percent REAL;
ALTER TABLE sale_items ADD COLUMN discount_reason TEXT;
ALTER TABLE sale_items ADD COLUMN line_net INTEGER;
ALTER TABLE sale_items ADD COLUMN cart_discount_share INTEGER;
UPDATE sale_items SET line_net = unit_price * quantity;