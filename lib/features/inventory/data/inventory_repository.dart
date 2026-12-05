import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/stock_repository.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../../sales/data/sales_repository.dart';
import 'excel_inventory.dart';
import '../domain/product.dart';
import '../domain/inventory_value.dart';
import '../domain/product_category.dart';

final Provider<InventoryRepository> inventoryRepositoryProvider =
    Provider<InventoryRepository>((ref) {
      return InventoryRepository(
        ref.watch(databaseProvider),
        () => ref.read(sessionProvider),
        () {
          // Refresh a dependent provider without creating a reverse dependency.
          if (!ref.mounted) return;
          ref.container.invalidate(inventoryProductsProvider, asReload: true);
          invalidateInventoryValue(ref.container);
          ref.container.invalidate(stockHistoryProvider);
          ref.container.invalidate(rangeSalesProvider);
        },
      );
    });

final inventoryProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) {
  ref.watch(sessionProvider);
  return ref.watch(inventoryRepositoryProvider).list();
});

final cashierSearchProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, query) {
      ref.watch(sessionProvider);
      return ref.watch(inventoryRepositoryProvider).searchForCashier(query);
    });

final stockHistoryProvider = FutureProvider.autoDispose
    .family<List<StockHistoryEntry>, int>((ref, productId) {
      ref.watch(sessionProvider);
      return ref.watch(inventoryRepositoryProvider).stockHistory(productId);
    });

final inventoryValueProvider = Provider.autoDispose
    .family<AsyncValue<InventoryValue>, InventoryValueFilter>((ref, filter) {
      final session = ref.watch(sessionProvider);
      if (session == null || !session.isAdmin) {
        return AsyncError(
          const InventoryException(
            'Only an administrator can view inventory value.',
          ),
          StackTrace.current,
        );
      }
      return ref.watch(_inventoryValueQuery((session, filter)));
    });

final _inventoryValueQuery = FutureProvider.autoDispose
    .family<InventoryValue, (Session, InventoryValueFilter)>((ref, request) {
      return ref.watch(inventoryRepositoryProvider).value(filter: request.$2);
    });

void invalidateInventoryValue(ProviderContainer container) =>
    container.invalidate(_inventoryValueQuery);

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
          'SELECT p.id, p.name, p.barcode, COALESCE(c.name, p.category) AS category, '
          'p.category_id, p.price, p.stock, p.low_stock_level'
          '${session.isAdmin ? ", COALESCE(NULLIF(p.cost, ''), 0) AS cost" : ''} FROM products p '
          'LEFT JOIN categories c ON c.id = p.category_id '
          'WHERE archived = 0 '
          'ORDER BY p.name COLLATE NOCASE, p.id',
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
            categoryId: row.read<int?>('category_id'),
            cost: session.isAdmin ? row.read<int>('cost') : null,
            price: row.read<int>('price'),
            stock: row.read<int>('stock'),
            lowStockLevel: row.read<int>('low_stock_level'),
          ),
        )
        .toList();
  }

  Future<InventoryValue> value({
    InventoryValueFilter filter = allInventoryValue,
  }) async {
    final session = _authorize(admin: true);
    // Only active products with positive stock count. Total cost is unit cost
    // times stock, retail is regular price times stock before discounts, and
    // potential profit is retail minus cost. Missing cost counts toward retail.
    // Negative stock is counted separately for the warning.
    final query = filter.search.trim();
    final conditions = [
      'p.archived = 0',
      if (filter.categoryId != null) 'p.category_id = ?',
      if (filter.lowOnly) 'p.stock <= p.low_stock_level',
      if (query.isNotEmpty) '(instr(lower(p.name), lower(?)) > 0 OR instr(lower(p.barcode), lower(?)) > 0)',
    ].join(' AND ');
    final rows = await _db
        .customSelect(
          '''
      WITH category_value AS (
        SELECT COALESCE(c.name, p.category) AS name,
          SUM(p.stock > 0) AS products,
          SUM(CASE WHEN p.stock > 0 THEN p.stock ELSE 0 END) AS units,
          SUM(CASE WHEN p.stock > 0 THEN COALESCE(NULLIF(p.cost, ''), 0) * p.stock ELSE 0 END) AS cost,
          SUM(CASE WHEN p.stock > 0 THEN p.price * p.stock ELSE 0 END) AS retail,
          SUM(p.stock > 0 AND COALESCE(NULLIF(p.cost, ''), 0) = 0) AS missing_cost,
          SUM(p.stock < 0) AS negative_stock
        FROM products p LEFT JOIN categories c ON c.id = p.category_id
        WHERE $conditions
        GROUP BY p.category_id, COALESCE(c.name, p.category)
      )
      SELECT *,
        SUM(products) OVER () AS total_products, SUM(units) OVER () AS total_units,
        SUM(cost) OVER () AS total_cost, SUM(retail) OVER () AS total_retail,
        SUM(missing_cost) OVER () AS total_missing_cost,
        SUM(negative_stock) OVER () AS total_negative_stock
      FROM category_value ORDER BY cost DESC, name COLLATE NOCASE
      ''',
          variables: [
            if (filter.categoryId case final id?) Variable(id),
            if (query.isNotEmpty) ...[Variable(query), Variable(query)],
          ],
        )
        .get();
    if (!identical(session, _authorize(admin: true))) {
      throw const InventoryException('Your session changed.');
    }
    if (rows.isEmpty) return const InventoryValue();
    final totals = rows.first;
    return InventoryValue(
      cost: totals.read<int>('total_cost'),
      retail: totals.read<int>('total_retail'),
      products: totals.read<int>('total_products'),
      units: totals.read<int>('total_units'),
      missingCost: totals.read<int>('total_missing_cost'),
      negativeStock: totals.read<int>('total_negative_stock'),
      categories: List.unmodifiable([
        for (final row in rows)
          if (row.read<int>('products') > 0)
            (
              name: row.read<String>('name'),
              products: row.read<int>('products'),
              units: row.read<int>('units'),
              cost: row.read<int>('cost'),
              retail: row.read<int>('retail'),
            ),
      ]),
    );
  }

  Future<Uint8List> exportExcel({String languageCode = 'en'}) async {
    final session = _authorize(admin: true);
    final (products, totals) = await _db.transaction(
      () async => (await list(), await value()),
    );
    if (!identical(session, _authorize(admin: true))) {
      throw const InventoryException('Your session changed.');
    }
    final categories = await _db
        .customSelect(
          'SELECT name, is_active FROM categories ORDER BY sort_order, name COLLATE NOCASE',
        )
        .get();
    final bytes = exportInventoryWorkbook(
      products,
      totals: totals,
      categories: [
        for (final row in categories)
          (
            name: row.read<String>('name'),
            active: row.read<int>('is_active') == 1,
          ),
      ],
      languageCode: languageCode,
    );
    await writeSessionAudit(
      _db,
      session,
      action: 'excel_export',
      target: 'Inventory',
      details: '${products.length} products',
    );
    if (!identical(session, _authorize(admin: true))) {
      throw const InventoryException('Your session changed.');
    }
    return bytes;
  }

  Future<List<Product>> searchForCashier(String query) async {
    final session = _authorize();
    final value = query.trim();
    if (value.isEmpty) return const [];
    final rows = await _db
        .customSelect(
          'SELECT p.id, p.name, p.barcode, COALESCE(c.name, p.category) AS category, '
          'p.category_id, ${session.isAdmin ? "p.cost" : "NULL"} AS cost, p.price, p.stock, p.low_stock_level '
          'FROM products p LEFT JOIN categories c ON c.id = p.category_id '
          'WHERE p.archived = 0 AND '
          '(instr(lower(p.name), lower(?)) > 0 OR '
          'instr(lower(p.barcode), lower(?)) > 0) '
          'ORDER BY p.name COLLATE NOCASE, p.id LIMIT 10',
          variables: [Variable(value), Variable(value)],
        )
        .get();
    if (!identical(session, _authorize())) {
      throw const InventoryException('Your session changed.');
    }
    return [for (final row in rows) _product(row)];
  }

  Future<Product?> findForRestock(String barcode) async {
    final session = _authorize(admin: true);
    final row = await _db
        .customSelect(
          'SELECT p.id, p.name, p.barcode, COALESCE(c.name, p.category) AS category, '
          'p.category_id, p.cost, p.price, p.stock, p.low_stock_level '
          'FROM products p LEFT JOIN categories c ON c.id = p.category_id '
          'WHERE p.barcode = ? AND p.archived = 0 LIMIT 1',
          variables: [Variable(barcode)],
        )
        .getSingleOrNull();
    if (!identical(session, _authorize(admin: true))) {
      throw const InventoryException('Your session changed.');
    }
    return row == null
        ? null
        : Product(
            id: row.read<int>('id'),
            name: row.read<String>('name'),
            barcode: row.read<String>('barcode'),
            category: row.read<String>('category'),
            categoryId: row.read<int?>('category_id'),
            cost: row.read<int>('cost'),
            price: row.read<int>('price'),
            stock: row.read<int>('stock'),
            lowStockLevel: row.read<int>('low_stock_level'),
          );
  }

  Future<StockChange> restock({
    required int productId,
    required int quantity,
    String note = '',
    int? newCost,
  }) async {
    _authorize(admin: true);
    final change = await StockRepository(_db, _session).restock(
      productId: productId,
      quantity: quantity,
      note: note,
      newCost: newCost,
    );
    _onChange();
    return change;
  }

  Future<StockChange> undoRestock(int logId) async {
    _authorize(admin: true);
    final change = await StockRepository(_db, _session).undoRestock(logId);
    _onChange();
    return change;
  }

  Future<List<StockHistoryEntry>> stockHistory(int productId) =>
      StockRepository(_db, _session).history(productId);

  Future<Product?> findCashierBarcode(String barcode) async {
    final session = _authorize();
    final row = await _db
        .customSelect(
          'SELECT p.id, p.name, p.barcode, COALESCE(c.name, p.category) AS category, '
          'p.category_id, ${session.isAdmin ? "p.cost" : "NULL"} AS cost, p.price, p.stock, p.low_stock_level '
          'FROM products p LEFT JOIN categories c ON c.id = p.category_id '
          'WHERE p.barcode = ? AND p.archived = 0 LIMIT 1',
          variables: [Variable(barcode)],
        )
        .getSingleOrNull();
    if (!identical(session, _authorize())) {
      throw const InventoryException('Your session changed.');
    }
    return row == null ? null : _product(row);
  }

  Product _product(QueryRow row) => Product(
    id: row.read<int>('id'),
    name: row.read<String>('name'),
    barcode: row.read<String>('barcode'),
    category: row.read<String>('category'),
    categoryId: row.read<int?>('category_id'),
    cost: row.readNullable<int>('cost'),
    price: row.read<int>('price'),
    stock: row.read<int>('stock'),
    lowStockLevel: row.read<int>('low_stock_level'),
  );

  Future<void> save(Product product, {int? id, required String reason}) =>
      _write(() => _save(product, id, reason));

  Future<void> importProducts(
    List<Product> products, {
    UnknownCategoryPolicy? unknownCategoryPolicy,
  }) => _write(() async {
    if (products.length > maxInventoryImportRows ||
        products.any(
          (product) =>
              product.name.trim().isEmpty ||
              product.name.trim().length > maxInventoryTextLength ||
              product.barcode.trim().isEmpty ||
              product.barcode.trim().length > maxInventoryBarcodeLength ||
              product.category.trim().isEmpty ||
              product.category.trim().length > maxInventoryCategoryLength ||
              product.price < 0 ||
              product.price > maxInventoryMoneyCentavos ||
              (product.cost ?? 0) < 0 ||
              (product.cost ?? 0) > maxInventoryMoneyCentavos ||
              product.stock < 0 ||
              product.stock > maxInventoryQuantity ||
              product.lowStockLevel < 0 ||
              product.lowStockLevel > maxInventoryQuantity,
        )) {
      throw const InventoryException(
        'The import has values outside supported limits.',
      );
    }
    for (final product in products) {
      final existing = await _byBarcode(product.barcode);
      if (existing?.read<int>('archived') == 1) {
        throw InventoryException(
          'Barcode ${product.barcode} belongs to archived product ${existing!.read<String>('name')}.',
        );
      }
      final categoryName = product.category.trim();
      var category = await _categoryByName(categoryName);
      if (category == null) {
        if (unknownCategoryPolicy == null) {
          throw InventoryException(
            'Unknown category “$categoryName”. Choose how to import it.',
          );
        }
        if (unknownCategoryPolicy == UnknownCategoryPolicy.others) {
          category = await _categoryByName('Others');
        } else {
          await _db.customStatement(
            'INSERT INTO categories (name, sort_order, is_active, is_default) '
            'VALUES (?, (SELECT COALESCE(MAX(sort_order), -1) + 1 FROM categories), 1, 0)',
            [categoryName],
          );
          category = await _categoryByName(categoryName);
        }
      }
      if (category == null) {
        throw const InventoryException('The Others category is unavailable.');
      }
      await _save(
        Product(
          id: product.id,
          name: product.name,
          barcode: product.barcode,
          category: category.read<String>('name'),
          categoryId: category.read<int>('id'),
          cost: product.cost,
          price: product.price,
          stock: product.stock,
          lowStockLevel: product.lowStockLevel,
        ),
        existing?.read<int>('id'),
        'Excel import',
      );
    }
    await writeSessionAudit(
      _db,
      _session(),
      action: 'excel_import',
      target: 'Inventory',
      details: '${products.length} rows imported',
    );
  });

  Future<void> delete(int id) => _write(() async {
    if (await hasSales(id)) {
      throw const InventoryException(
        'Archive this product to keep its sales history.',
      );
    }
    final row = await _existing(id);
    await StockRepository(_db, _session).adjust(
      productId: id,
      name: row.read<String>('name'),
      previous: row.read<int>('stock'),
      stock: 0,
      reason: 'Product deleted',
    );
    await _db.customStatement('DELETE FROM products WHERE id = ?', [id]);
    await writeSessionAudit(
      _db,
      _session(),
      action: 'product_deleted',
      target: row.read<String>('name'),
    );
  });

  Future<bool> hasSales(int id) async {
    final session = _authorize(admin: true);
    final row = await _db
        .customSelect(
          'SELECT 1 FROM sale_items WHERE product_id = ? LIMIT 1',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (!identical(session, _authorize(admin: true))) {
      throw const InventoryException('Your session changed.');
    }
    return row != null;
  }

  Future<void> archive(int id) => _write(() async {
    final row = await _existing(id);
    await _db.customStatement('UPDATE products SET archived = 1 WHERE id = ?', [
      id,
    ]);
    await writeSessionAudit(
      _db,
      _session(),
      action: 'product_archived',
      target: row.read<String>('name'),
    );
  });

  Future<void> _write(Future<void> Function() action) async {
    final session = _authorize(admin: true);
    await _db.transaction(() async {
      if (!identical(session, _authorize(admin: true))) {
        throw const InventoryException('Your session changed.');
      }
      await action();
      if (!identical(session, _authorize(admin: true))) {
        throw const InventoryException('Your session changed.');
      }
    });
    _onChange();
  }

  Future<QueryRow?> _byBarcode(String barcode) => _db
      .customSelect(
        'SELECT id, name, archived FROM products WHERE barcode = ?',
        variables: [Variable(barcode)],
      )
      .getSingleOrNull();

  Future<QueryRow> _existing(int id) async {
    final row = await _db
        .customSelect(
          'SELECT name, stock, price, cost FROM products WHERE id = ? AND archived = 0',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (row == null) {
      throw const InventoryException('This product no longer exists.');
    }
    return row;
  }

  Future<void> _save(Product product, int? id, String reason) async {
    final duplicate = await _byBarcode(product.barcode);
    if (duplicate != null && duplicate.read<int>('id') != id) {
      throw InventoryException(
        'That barcode already belongs to ${duplicate.read<String>('name')}.',
      );
    }
    final category = product.categoryId == null
        ? await _categoryByName(canonicalCategoryName(product.category))
        : await _db
              .customSelect(
                'SELECT id, name FROM categories WHERE id = ?',
                variables: [Variable(product.categoryId!)],
              )
              .getSingleOrNull();
    if (category == null) {
      throw InventoryException('Unknown category “${product.category}”.');
    }
    final categoryId = category.read<int>('id');
    final categoryName = category.read<String>('name');
    final fields = [
      product.name,
      product.barcode,
      categoryName,
      categoryId,
      product.cost!,
      product.price,
      product.lowStockLevel,
    ];
    var previous = 0;
    QueryRow? before;
    if (id == null) {
      id = await _db.customInsert(
        'INSERT INTO products (name, barcode, category, category_id, cost, price, low_stock_level) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        variables: fields.map((value) => Variable(value)).toList(),
      );
    } else {
      before = await _existing(id);
      previous = before.read<int>('stock');
      await _db.customStatement(
        'UPDATE products SET name = ?, barcode = ?, category = ?, category_id = ?, cost = ?, '
        'price = ?, low_stock_level = ? WHERE id = ?',
        [...fields, id],
      );
    }
    if (before == null) {
      await writeSessionAudit(
        _db,
        _session(),
        action: 'product_created',
        target: product.name,
      );
    } else {
      await writeSessionAudit(
        _db,
        _session(),
        action: 'product_edited',
        target: product.name,
      );
      final priceChanged = before.read<int>('price') != product.price;
      final costChanged = before.read<int>('cost') != product.cost;
      if (priceChanged || costChanged) {
        await writeSessionAudit(
          _db,
          _session(),
          action: 'product_price_or_cost_changed',
          target: product.name,
          details: [
            if (priceChanged) 'price changed',
            if (costChanged) 'cost changed',
          ].join('; '),
        );
      }
    }
    if (previous != product.stock && reason.trim().isEmpty) {
      throw const InventoryException('Enter a reason for the stock change.');
    }
    await StockRepository(_db, _session).adjust(
      productId: id,
      name: product.name,
      previous: previous,
      stock: product.stock,
      reason: reason,
    );
  }

  Future<QueryRow?> _categoryByName(String name) => _db
      .customSelect(
        'SELECT id, name FROM categories '
        'WHERE lower(trim(name)) = lower(trim(?))',
        variables: [Variable(name)],
      )
      .getSingleOrNull();
}

class InventoryException implements Exception {
  const InventoryException(this.message);
  final String message;
  @override
  String toString() => message;
}
