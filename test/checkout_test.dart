import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/pin_hash.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/stock_repository.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';

void main() {
  test('checkout verifies discounts and commits the sale, items and stock together', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
      'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
      [PinHash.create('9842')],
    );
    await db.customStatement(
      "INSERT INTO users (name, role, pin_hash, must_change_pin) "
      "VALUES ('Cashier', 'cashier', ?, 0)",
      [PinHash.create('4321')],
    );
    for (final (name, barcode) in [('Filter', '001'), ('Belt', '002')]) {
      await db.customStatement(
        'INSERT INTO products (name, barcode, category, category_id, cost, price, stock) '
        "VALUES (?, ?, 'Engine', (SELECT id FROM categories WHERE name = 'Engine'), 900, 1500, 3)",
        [name, barcode],
      );
    }

    const cashier = Session(
      user: LoginUser(2, 'Cashier'),
      role: UserRole.cashier,
      mustChangePin: false,
    );
    final stock = StockRepository(db, () => cashier);
    await expectLater(
      stock.adjust(
        productId: 1,
        name: 'Filter',
        previous: 3,
        stock: 9,
        reason: 'Adjustment',
      ),
      throwsA(isA<StockException>()),
    );
    await expectLater(
      stock.deductSaleItem(1, 1),
      throwsA(isA<StockException>()),
    );
    var notifications = 0;
    final repository = CheckoutRepository(
      db,
      () => cashier,
      () => notifications++,
    );
    const cart = <CartLine>[
      (id: 1, barcode: '001', price: 1500, quantity: 2),
      (id: 2, barcode: '002', price: 1500, quantity: 1),
    ];
    await expectLater(
      repository.checkout(cart, discount: 200, cash: 5000, adminPin: '1234'),
      throwsA(isA<CheckoutException>()),
    );
    await expectLater(
      repository.checkout(
        [(id: 1, barcode: '001', price: 1500, quantity: 4)],
        discount: 0,
        cash: 6000,
      ),
      throwsA(isA<CheckoutException>()),
    );

    await db.customStatement('''
      CREATE TRIGGER fail_last_log BEFORE INSERT ON stock_logs
      WHEN NEW.product_id = 2
      BEGIN
        SELECT RAISE(ABORT, 'test rollback');
      END
    ''');
    await expectLater(
      repository.checkout(cart, discount: 200, cash: 5000, adminPin: '9842'),
      throwsException,
    );
    expect(notifications, 0);
    for (final table in ['sales', 'sale_items', 'stock_logs']) {
      expect(await db.customSelect('SELECT id FROM $table').get(), isEmpty);
    }
    expect(
      (await db.customSelect('SELECT stock FROM products ORDER BY id').get())
          .map((row) => row.read<int>('stock')),
      [3, 3],
    );

    await db.customStatement('DROP TRIGGER fail_last_log');
    final receipt = await repository.checkout(
      cart,
      discount: 200,
      cash: 5000,
      adminPin: '9842',
      customer: 'Nina',
      vehicle: 'Wave 125 · ABC 1234',
    );
    expect(notifications, 1);
    expect(receipt.total, 4300);
    expect(receipt.change, 700);
    await expectLater(
      stock.deductSaleItem(receipt.id, 1),
      throwsA(isA<StockException>()),
    );
    final sale = await db
        .customSelect(
          'SELECT user_id, total, discount, cash_received, change FROM sales',
        )
        .getSingle();
    expect(sale.data.values, [2, 4300, 200, 5000, 700]);
    final items = await db
        .customSelect(
          'SELECT sale_id, product_name, quantity, unit_price FROM sale_items ORDER BY id',
        )
        .get();
    expect(items.map((row) => row.data.values.toList()), [
      [receipt.id, 'Filter', 2, 1500],
      [receipt.id, 'Belt', 1, 1500],
    ]);
    final logs = await db
        .customSelect(
          'SELECT user_id, previous_stock, new_stock, reason FROM stock_logs ORDER BY id',
        )
        .get();
    expect(logs.map((row) => row.data.values.toList()), [
      [2, 3, 1, 'Sale #${receipt.id}'],
      [2, 3, 2, 'Sale #${receipt.id}'],
    ]);
    expect(
      (await db.customSelect('SELECT stock FROM products ORDER BY id').get())
          .map((row) => row.read<int>('stock')),
      [1, 2],
    );

    await db.customStatement(
      "UPDATE products SET name = 'Renamed filter', price = 9999 WHERE id = 1",
    );
    await db.customStatement(
      "UPDATE settings SET shop_name = 'Changed shop', address = 'Changed address' WHERE id = 1",
    );
    final detail = await SalesRepository(
      db,
      () => cashier,
      () {},
    ).detail(receipt.id);
    expect(detail.receipt.shopName, receipt.shopName);
    expect(detail.receipt.address, receipt.address);
    expect(detail.receipt.items.first.name, 'Filter');
    expect(detail.receipt.items.first.price, 1500);
    expect(detail.receipt.customer, 'Nina');
    expect(detail.receipt.vehicle, 'Wave 125 · ABC 1234');
    expect(detail.receipt.total, 4300);
  });
}
