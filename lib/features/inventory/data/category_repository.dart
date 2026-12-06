import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/store_template.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../domain/product_category.dart';
import 'inventory_repository.dart';

final Provider<CategoryRepository> categoryRepositoryProvider =
    Provider<CategoryRepository>((ref) {
      return CategoryRepository(
        ref.watch(databaseProvider),
        () => ref.read(sessionProvider),
        () {
          if (!ref.mounted) return;
          ref.container.invalidate(productCategoriesProvider, asReload: true);
          ref.container.invalidate(
            allProductCategoriesProvider,
            asReload: true,
          );
          ref.container.invalidate(categoryMigrationReportProvider);
          ref.container.invalidate(inventoryProductsProvider, asReload: true);
          ref.container.invalidate(inventoryPageProvider, asReload: true);
          ref.container.invalidate(homeLowStockProvider, asReload: true);
          ref.container.invalidate(lowStockAlertsProvider, asReload: true);
          invalidateInventoryValue(ref.container);
        },
      );
    });

final FutureProvider<List<ProductCategory>> productCategoriesProvider =
    FutureProvider.autoDispose<List<ProductCategory>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(categoryRepositoryProvider).list();
    });

final FutureProvider<List<ProductCategory>> allProductCategoriesProvider =
    FutureProvider.autoDispose<List<ProductCategory>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(categoryRepositoryProvider).list(includeInactive: true);
    });

final FutureProvider<List<CategoryMigrationEntry>>
categoryMigrationReportProvider =
    FutureProvider.autoDispose<List<CategoryMigrationEntry>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(categoryRepositoryProvider).migrationReport();
    });

class CategoryRepository {
  CategoryRepository(this._db, this._session, this._onChange);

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

  Future<List<ProductCategory>> list({bool includeInactive = false}) async {
    final session = _authorize();
    final rows = await _db
        .customSelect(
          'SELECT c.id, c.name, c.sort_order, c.is_active, c.is_default, '
          '(SELECT COUNT(*) FROM products p WHERE p.category_id = c.id) AS product_count '
          'FROM categories c '
          '${includeInactive ? '' : 'WHERE is_active = 1 '}'
          'ORDER BY sort_order, name COLLATE NOCASE, id',
        )
        .get();
    if (!identical(session, _authorize())) {
      throw const InventoryException('Your session changed.');
    }
    return [for (final row in rows) _category(row)];
  }

  Future<List<CategoryMigrationEntry>> migrationReport() async {
    final session = _authorize();
    final rows = await _db
        .customSelect(
          'SELECT from_category, to_category, product_count '
          'FROM category_migration_log ORDER BY id',
        )
        .get();
    if (!identical(session, _authorize())) {
      throw const InventoryException('Your session changed.');
    }
    return [
      for (final row in rows)
        CategoryMigrationEntry(
          fromName: row.read<String>('from_category'),
          toName: row.read<String>('to_category'),
          productCount: row.read<int>('product_count'),
        ),
    ];
  }

  Future<void> applyStoreTemplate(StoreTemplate template) async {
    final session = _authorize(admin: true);
    await _write(session, () async {
      await _db.customStatement(
        'UPDATE settings SET store_template = ? WHERE id = 1',
        [template.id],
      );
      await writeSessionAudit(
        _db,
        session,
        action: 'store_template_changed',
        target: template.id,
      );
      final current = await _db
          .customSelect('SELECT name FROM categories')
          .get();
      final names = current
          .map((category) => category.read<String>('name').toLowerCase())
          .toSet();
      final missing = template.categories
          .where((name) => !names.contains(name.toLowerCase()))
          .toList();
      for (final name in missing) {
        await _db.customStatement(
          'INSERT INTO categories (name, sort_order, is_active, is_default) '
          'VALUES (?, (SELECT COALESCE(MAX(sort_order), -1) + 1 FROM categories), 1, 1)',
          [name],
        );
        await writeSessionAudit(
          _db,
          session,
          action: 'category_created',
          target: name,
          details: 'Added as a default from the selected store template.',
        );
      }
    });
  }

  Future<ProductCategory> create(String name) async {
    final session = _authorize(admin: true);
    final clean = _cleanName(name);
    return _write(session, () async {
      await _ensureUnique(clean);
      await _db.customStatement(
        'INSERT INTO categories (name, sort_order, is_active, is_default) '
        'VALUES (?, (SELECT COALESCE(MAX(sort_order), -1) + 1 FROM categories), 1, 0)',
        [clean],
      );
      final row = await _byName(clean);
      return _category(row!);
    });
  }

  Future<void> rename(int id, String name) async {
    final session = _authorize(admin: true);
    final clean = _cleanName(name);
    await _write(session, () async {
      final current = await _byId(id);
      if (current == null) {
        throw const InventoryException('Category not found.');
      }
      await _ensureUnique(clean, exceptId: id);
      await _db.customStatement('UPDATE categories SET name = ? WHERE id = ?', [
        clean,
        id,
      ]);
      await _db.customStatement(
        'UPDATE products SET category = ? WHERE category_id = ?',
        [clean, id],
      );
    });
  }

  Future<void> setActive(int id, bool active) async {
    final session = _authorize(admin: true);
    await _write(session, () async {
      if (await _byId(id) == null) {
        throw const InventoryException('Category not found.');
      }
      await _db.customStatement(
        'UPDATE categories SET is_active = ? WHERE id = ?',
        [active ? 1 : 0, id],
      );
    });
  }

  Future<void> move(int id, int direction) async {
    final session = _authorize(admin: true);
    await _write(session, () async {
      final rows = await _db
          .customSelect(
            'SELECT id, sort_order FROM categories ORDER BY sort_order, id',
          )
          .get();
      final index = rows.indexWhere((row) => row.read<int>('id') == id);
      final target = index + direction.sign;
      if (index < 0 || target < 0 || target >= rows.length) return;
      final first = rows[index];
      final second = rows[target];
      await _db.customStatement(
        'UPDATE categories SET sort_order = ? WHERE id = ?',
        [second.read<int>('sort_order'), first.read<int>('id')],
      );
      await _db.customStatement(
        'UPDATE categories SET sort_order = ? WHERE id = ?',
        [first.read<int>('sort_order'), second.read<int>('id')],
      );
    });
  }

  Future<void> delete(int id) async {
    final session = _authorize(admin: true);
    await _write(session, () async {
      final row = await _byId(id);
      if (row == null) throw const InventoryException('Category not found.');
      final count = await _db
          .customSelect(
            'SELECT COUNT(*) AS count FROM products WHERE category_id = ?',
            variables: [Variable(id)],
          )
          .getSingle();
      final products = count.read<int>('count');
      if (products > 0) {
        throw InventoryException('Move $products products first.');
      }
      await _db.customStatement('DELETE FROM categories WHERE id = ?', [id]);
    });
  }

  Future<int> productCount(int categoryId) async {
    _authorize();
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS count FROM products WHERE category_id = ?',
          variables: [Variable(categoryId)],
        )
        .getSingle();
    return row.read<int>('count');
  }

  Future<ProductCategory?> findByName(String name) async {
    _authorize();
    final row = await _byName(name.trim());
    return row == null ? null : _category(row);
  }

  Future<int> resolveName(String name) async {
    final category = await findByName(name);
    if (category == null) {
      throw InventoryException('Unknown category “${name.trim()}”.');
    }
    return category.id;
  }

  Future<T> _write<T>(Session session, Future<T> Function() action) async {
    final result = await _db.transaction(() async {
      if (!identical(session, _authorize(admin: true))) {
        throw const InventoryException('Your session changed.');
      }
      final result = await action();
      if (!identical(session, _authorize(admin: true))) {
        throw const InventoryException('Your session changed.');
      }
      return result;
    });
    _onChange();
    return result;
  }

  Future<void> _ensureUnique(String name, {int? exceptId}) async {
    final row = await _byName(name);
    if (row != null && row.read<int>('id') != exceptId) {
      throw const InventoryException(
        'A category with that name already exists.',
      );
    }
  }

  Future<QueryRow?> _byName(String name) => _db
      .customSelect(
        'SELECT c.id, c.name, c.sort_order, c.is_active, c.is_default, '
        '(SELECT COUNT(*) FROM products p WHERE p.category_id = c.id) AS product_count '
        'FROM categories c '
        'WHERE lower(trim(name)) = lower(trim(?))',
        variables: [Variable(name)],
      )
      .getSingleOrNull();

  Future<QueryRow?> _byId(int id) => _db
      .customSelect(
        'SELECT c.id, c.name, c.sort_order, c.is_active, c.is_default, '
        '(SELECT COUNT(*) FROM products p WHERE p.category_id = c.id) AS product_count '
        'FROM categories c WHERE c.id = ?',
        variables: [Variable(id)],
      )
      .getSingleOrNull();

  ProductCategory _category(QueryRow row) => ProductCategory(
    id: row.read<int>('id'),
    name: row.read<String>('name'),
    sortOrder: row.read<int>('sort_order'),
    isActive: row.read<int>('is_active') == 1,
    isDefault: row.read<int>('is_default') == 1,
    productCount: row.read<int>('product_count'),
  );

  String _cleanName(String name) {
    final clean = name.trim();
    if (clean.isEmpty) throw const InventoryException('Enter a category name.');
    if (clean.length > 30) {
      throw const InventoryException(
        'Category names can be 30 characters maximum.',
      );
    }
    return clean;
  }
}
