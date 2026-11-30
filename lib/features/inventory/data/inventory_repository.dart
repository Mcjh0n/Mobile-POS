import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../domain/product.dart';

final Provider<InventoryRepository> inventoryRepositoryProvider =
    Provider<InventoryRepository>((ref) {
      return InventoryRepository(
        ref.watch(databaseProvider),
        () => ref.read(sessionProvider),
        () => ref.invalidate(inventoryProductsProvider),
      );
    });

final inventoryProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) {
  ref.watch(sessionProvider);
  return ref.watch(inventoryRepositoryProvider).list();
});

class InventoryRepository {
  InventoryRepository(this._db, this._session, this._onChange);

  final AppDatabase _db;
  final Session? Function() _session;
  final void Function() _onChange;

  Session _authorize({bool admin = false}) {
    final session = _session();
    if (session == null ||
        session.mustChangePin ||
        (admin && !session.isAdmin)) {
      throw const InventoryException('You do not have access to this action.');
    }
    return session;
  }

  Future<List<Product>> list() async {
    final session = _authorize();
    final rows = await _db
        .customSelect(
          'SELECT id, name, barcode, category, price, stock, low_stock_level'
          '${session.isAdmin ? ', cost' : ''} FROM products '
          'ORDER BY name COLLATE NOCASE, id',
        )
        .get();
    if (!identical(session, _authorize())) {
      throw const InventoryException('Your session changed.');
    }
    return rows
        .map(
          (row) => Product(
            id: row.read<int>('id'),
            name: row.read<String>('name'),
            barcode: row.read<String>('barcode'),
            category: row.read<String>('category'),
            cost: session.isAdmin ? row.read<int>('cost') : null,
            price: row.read<int>('price'),
            stock: row.read<int>('stock'),
            lowStockLevel: row.read<int>('low_stock_level'),
          ),
        )
        .toList();
  }

  Future<void> save(Product product, {int? id, required String reason}) =>
      _write((user) => _save(product, id, user, reason));

  Future<void> importProducts(List<Product> products) => _write((user) async {
    for (final product in products) {
      final existing = await _byBarcode(product.barcode);
      await _save(product, existing?.read<int>('id'), user, 'Excel import');
    }
  });

  Future<void> delete(int id) => _write((user) async {
    final row = await _existing(id);
    await _changeStock(
      id,
      row.read<String>('name'),
      row.read<int>('stock'),
      0,
      user,
      'Product deleted',
    );
    await _db.customStatement('DELETE FROM products WHERE id = ?', [id]);
  });

  Future<void> _write(Future<void> Function(int user) action) async {
    final session = _authorize(admin: true);
    await _db.transaction(() async {
      if (!identical(session, _authorize(admin: true))) {
        throw const InventoryException('Your session changed.');
      }
      await action(session.user.id);
      if (!identical(session, _authorize(admin: true))) {
        throw const InventoryException('Your session changed.');
      }
    });
    _onChange();
  }

  Future<QueryRow?> _byBarcode(String barcode) => _db
      .customSelect(
        'SELECT id FROM products WHERE barcode = ?',
        variables: [Variable(barcode)],
      )
      .getSingleOrNull();

  Future<QueryRow> _existing(int id) async {
    final row = await _db
        .customSelect(
          'SELECT name, stock FROM products WHERE id = ?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (row == null) {
      throw const InventoryException('This product no longer exists.');
    }
    return row;
  }

  Future<void> _save(Product product, int? id, int user, String reason) async {
    final duplicate = await _byBarcode(product.barcode);
    if (duplicate != null && duplicate.read<int>('id') != id) {
      throw const InventoryException(
        'That barcode already belongs to another product.',
      );
    }
    final fields = [
      product.name,
      product.barcode,
      product.category,
      product.cost!,
      product.price,
      product.lowStockLevel,
    ];
    var previous = 0;
    if (id == null) {
      id = await _db.customInsert(
        'INSERT INTO products (name, barcode, category, cost, price, low_stock_level) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        variables: fields.map((value) => Variable(value)).toList(),
      );
    } else {
      previous = (await _existing(id)).read<int>('stock');
      await _db.customStatement(
        'UPDATE products SET name = ?, barcode = ?, category = ?, cost = ?, '
        'price = ?, low_stock_level = ? WHERE id = ?',
        [...fields, id],
      );
    }
    await _changeStock(id, product.name, previous, product.stock, user, reason);
  }

  Future<void> _changeStock(
    int id,
    String name,
    int previous,
    int stock,
    int user,
    String reason,
  ) async {
    if (stock == previous) return;
    if (reason.trim().isEmpty) {
      throw const InventoryException('Enter a reason for the stock change.');
    }
    await _db.customStatement('UPDATE products SET stock = ? WHERE id = ?', [
      stock,
      id,
    ]);
    await _db.customStatement(
      'INSERT INTO stock_logs (product_id, product_name, user_id, previous_stock, new_stock, reason) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [id, name, user, previous, stock, reason.trim()],
    );
  }
}

class InventoryException implements Exception {
  const InventoryException(this.message);
  final String message;
  @override
  String toString() => message;
}
