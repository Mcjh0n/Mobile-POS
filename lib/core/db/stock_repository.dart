import 'package:drift/drift.dart';

import '../../features/auth/domain/session.dart';
import 'app_database.dart';

class StockRepository {
  const StockRepository(this._db, this._session);

  final AppDatabase _db;
  final Session? Function() _session;

  Future<void> adjust({
    required int productId,
    required String name,
    required int previous,
    required int stock,
    required String reason,
  }) async {
    final actor = _session();
    if (actor == null || !actor.isAdmin) {
      throw const StockException('Only an administrator can adjust stock.');
    }
    await _db.transaction(
      () => _changeStock(actor, productId, name, previous, stock, reason),
    );
  }

  Future<void> deductSaleItem(int saleId, int productId) async {
    final actor = _session();
    if (actor == null || actor.mustChangePin) {
      throw const StockException('Sign in to deduct stock for a sale.');
    }
    final reason = 'Sale #$saleId';
    await _db.transaction(() async {
      final item = await _db
          .customSelect(
            'SELECT p.stock, i.product_name, i.quantity '
            'FROM sale_items i JOIN products p ON p.id = i.product_id '
            'JOIN sales s ON s.id = i.sale_id '
            'WHERE i.sale_id = ? AND i.product_id = ? AND s.user_id = ? '
            'AND NOT EXISTS (SELECT 1 FROM sale_reversals r WHERE r.sale_id = s.id) '
            'AND NOT EXISTS (SELECT 1 FROM stock_logs l WHERE l.product_id = p.id '
            'AND l.reason = ? AND l.previous_stock > l.new_stock)',
            variables: [
              Variable(saleId),
              Variable(productId),
              Variable(actor.user.id),
              Variable(reason),
            ],
          )
          .getSingleOrNull();
      if (item == null) {
        throw const StockException(
          'This sale item is unavailable for stock deduction.',
        );
      }
      final previous = item.read<int>('stock');
      final remaining = previous - item.read<int>('quantity');
      await _changeStock(
        actor,
        productId,
        item.read<String>('product_name'),
        previous,
        remaining,
        reason,
      );
    });
  }

  Future<void> _changeStock(
    Session actor,
    int id,
    String name,
    int previous,
    int stock,
    String reason,
  ) async {
    if (!identical(actor, _session())) {
      throw const StockException('Your session changed.');
    }
    if (stock == previous) return;
    if (reason.trim().isEmpty || stock < 0) {
      throw const StockException('Enter a valid stock quantity and reason.');
    }
    final updated = await _db.customUpdate(
      'UPDATE products SET stock = ? WHERE id = ? AND stock = ?',
      variables: [Variable(stock), Variable(id), Variable(previous)],
    );
    if (updated != 1) {
      throw const StockException(
        'Stock changed. Refresh the product and try again.',
      );
    }
    await _db.customStatement(
      'INSERT INTO stock_logs (product_id, product_name, user_id, '
      'previous_stock, new_stock, reason) VALUES (?, ?, ?, ?, ?, ?)',
      [id, name, actor.user.id, previous, stock, reason.trim()],
    );
    if (!identical(actor, _session())) {
      throw const StockException('Your session changed.');
    }
  }
}

class StockException implements Exception {
  const StockException(this.message);
  final String message;
}
