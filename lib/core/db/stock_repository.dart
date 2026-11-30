import 'app_database.dart';

class StockRepository {
  const StockRepository(this._db);

  final AppDatabase _db;

  Future<void> changeStock(
    int id,
    String name,
    int previous,
    int stock,
    int user,
    String reason,
  ) async {
    if (stock == previous) return;
    if (reason.trim().isEmpty) {
      throw ArgumentError('Enter a reason for the stock change.');
    }
    await _db.transaction(() async {
      await _db.customStatement('UPDATE products SET stock = ? WHERE id = ?', [
        stock,
        id,
      ]);
      await _db.customStatement(
        'INSERT INTO stock_logs (product_id, product_name, user_id, '
        'previous_stock, new_stock, reason) VALUES (?, ?, ?, ?, ?, ?)',
        [id, name, user, previous, stock, reason.trim()],
      );
    });
  }
}
