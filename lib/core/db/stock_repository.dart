import 'package:drift/drift.dart';

import '../../features/auth/domain/session.dart';
import 'app_database.dart';
import 'audit_log.dart';

class StockRepository {
  const StockRepository(this._db, this._session);

  final AppDatabase _db;
  final Session? Function() _session;

  static const maxStock = 100000;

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

  Future<StockChange> restock({
    required int productId,
    required int quantity,
    String note = '',
    int? newCost,
  }) async {
    final actor = _admin();
    if (quantity < 1 || quantity > maxStock) {
      throw const StockException('Enter a quantity from 1 to 100,000.');
    }
    if (newCost != null && newCost < 0) {
      throw const StockException('Enter a valid cost price.');
    }
    final change = await _db.transaction(() async {
      final product = await _db
          .customSelect(
            'SELECT name, stock, cost FROM products WHERE id = ? AND archived = 0',
            variables: [Variable(productId)],
          )
          .getSingleOrNull();
      if (product == null) {
        throw const StockException('This product no longer exists.');
      }
      final previous = product.read<int>('stock');
      if (quantity > maxStock - previous) {
        throw const StockException('Stock cannot exceed 100,000 units.');
      }
      final next = previous + quantity;
      final oldCost = product.read<int>('cost');
      final cost = newCost ?? oldCost;
      final updated = await _db.customUpdate(
        'UPDATE products SET stock = ?, cost = ? WHERE id = ? AND stock = ?',
        variables: [
          Variable(next),
          Variable(cost),
          Variable(productId),
          Variable(previous),
        ],
      );
      if (updated != 1) {
        throw const StockException(
          'Stock changed. Refresh the product and try again.',
        );
      }
      final logId = await _db.customInsert(
        'INSERT INTO stock_logs (product_id, product_name, user_id, '
        'previous_stock, new_stock, reason, note, previous_cost, new_cost) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable(productId),
          Variable(product.read<String>('name')),
          Variable(actor.user.id),
          Variable(previous),
          Variable(next),
          const Variable('Restock'),
          Variable(note.trim()),
          Variable(oldCost),
          Variable(newCost),
        ],
      );
      await writeSessionAudit(
        _db,
        actor,
        action: 'stock_restock',
        target: product.read<String>('name'),
        details:
            '$previous -> $next units${note.trim().isEmpty ? '' : ' · ${note.trim()}'}',
      );
      _checkSession(actor);
      return StockChange(
        logId: logId,
        productId: productId,
        productName: product.read<String>('name'),
        quantity: quantity,
        previousStock: previous,
        stock: next,
      );
    });
    return change;
  }

  Future<StockChange> undoRestock(int logId) async {
    final actor = _admin();
    return _db.transaction(() async {
      final row = await _db
          .customSelect(
            'SELECT l.product_id, l.product_name, l.previous_stock AS restock_before, '
            'l.new_stock AS restock_after, l.previous_cost, l.new_cost, '
            'p.stock, p.cost FROM stock_logs l JOIN products p ON p.id = l.product_id '
            "WHERE l.id = ? AND l.reason = 'Restock' AND l.reversed_log_id IS NULL "
            'AND NOT EXISTS (SELECT 1 FROM stock_logs r WHERE r.reversed_log_id = l.id)',
            variables: [Variable(logId)],
          )
          .getSingleOrNull();
      if (row == null) {
        throw const StockException(
          'This restock was already undone or removed.',
        );
      }
      final productId = row.read<int>('product_id');
      final productName = row.read<String>('product_name');
      final quantity =
          row.read<int>('restock_after') - row.read<int>('restock_before');
      final previous = row.read<int>('stock');
      if (quantity < 1 || previous < quantity) {
        throw const StockException(
          'Current stock is too low to undo this restock safely.',
        );
      }
      final next = previous - quantity;
      final oldCost = row.readNullable<int>('previous_cost');
      final restockCost = row.readNullable<int>('new_cost');
      final currentCost = row.read<int>('cost');
      final nextCost =
          oldCost != null && restockCost != null && currentCost == restockCost
          ? oldCost
          : currentCost;
      final updated = await _db.customUpdate(
        'UPDATE products SET stock = ?, cost = ? WHERE id = ? AND stock = ?',
        variables: [
          Variable(next),
          Variable(nextCost),
          Variable(productId),
          Variable(previous),
        ],
      );
      if (updated != 1) {
        throw const StockException(
          'Stock changed. Refresh the product and try again.',
        );
      }
      final reversalId = await _db.customInsert(
        'INSERT INTO stock_logs (product_id, product_name, user_id, '
        'previous_stock, new_stock, reason, note, reversed_log_id, '
        'previous_cost, new_cost) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable(productId),
          Variable(productName),
          Variable(actor.user.id),
          Variable(previous),
          Variable(next),
          const Variable('Undo restock'),
          Variable('Reversal of restock #$logId'),
          Variable(logId),
          Variable(currentCost),
          Variable(nextCost),
        ],
      );
      await writeSessionAudit(
        _db,
        actor,
        action: 'stock_restock_undone',
        target: productName,
        details: '$previous -> $next units; restock log #$logId',
      );
      _checkSession(actor);
      return StockChange(
        logId: reversalId,
        productId: productId,
        productName: productName,
        quantity: -quantity,
        previousStock: previous,
        stock: next,
      );
    });
  }

  Future<List<StockHistoryEntry>> history(int productId) async {
    final actor = _session();
    if (actor == null || actor.mustChangePin) {
      throw const StockException('Sign in to view stock history.');
    }
    final rows = await _db
        .customSelect(
          'SELECT l.id, l.created_at, u.name AS user, l.previous_stock, '
          'l.new_stock, l.reason, l.note FROM stock_logs l '
          'JOIN users u ON u.id = l.user_id WHERE l.product_id = ? '
          'ORDER BY l.id DESC LIMIT 50',
          variables: [Variable(productId)],
        )
        .get();
    _checkSession(actor);
    return [
      for (final row in rows)
        StockHistoryEntry(
          id: row.read<int>('id'),
          date: DateTime.parse('${row.read<String>('created_at')}Z').toLocal(),
          user: row.read<String>('user'),
          previousStock: row.read<int>('previous_stock'),
          stock: row.read<int>('new_stock'),
          reason: row.read<String>('reason'),
          note: row.read<String>('note'),
        ),
    ];
  }

  Session _admin() {
    final actor = _session();
    if (actor == null || actor.mustChangePin || !actor.isAdmin) {
      throw const StockException('Only an administrator can restock products.');
    }
    return actor;
  }

  void _checkSession(Session actor) {
    if (!identical(actor, _session())) {
      throw const StockException('Your session changed.');
    }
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
    await writeSessionAudit(
      _db,
      actor,
      action: 'stock_adjustment',
      target: name,
      details: '$previous -> $stock units · ${reason.trim()}',
    );
    if (!identical(actor, _session())) {
      throw const StockException('Your session changed.');
    }
  }
}

class StockChange {
  const StockChange({
    required this.logId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.previousStock,
    required this.stock,
  });

  final int logId;
  final int productId;
  final String productName;
  final int quantity;
  final int previousStock;
  final int stock;
}

class StockHistoryEntry {
  const StockHistoryEntry({
    required this.id,
    required this.date,
    required this.user,
    required this.previousStock,
    required this.stock,
    required this.reason,
    required this.note,
  });

  final int id;
  final DateTime date;
  final String user;
  final int previousStock;
  final int stock;
  final String reason;
  final String note;
  int get quantity => stock - previousStock;
}

class StockException implements Exception {
  const StockException(this.message);
  final String message;
}
