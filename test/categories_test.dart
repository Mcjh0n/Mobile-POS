import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/config/store_template.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/inventory/data/category_repository.dart';
import 'package:pos_mobile/features/inventory/data/excel_inventory.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/inventory/domain/product_category.dart';
import 'package:pos_mobile/features/inventory/presentation/category_picker_sheet.dart';
import 'package:pos_mobile/features/inventory/presentation/categories_screen.dart';
import 'package:pos_mobile/features/inventory/presentation/inventory_screen.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

const _admin = Session(
  user: LoginUser(1, 'Admin'),
  role: UserRole.admin,
  mustChangePin: false,
);
const _cashier = Session(
  user: LoginUser(2, 'Cashier'),
  role: UserRole.cashier,
  mustChangePin: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader(PosStyle.family)
      ..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'));
    await loader.load();
  });

  test('version 6 category migration maps aliases and preserves unknown names', () async {
    final legacy = sqlite.sqlite3.openInMemory();
    legacy.execute('PRAGMA user_version = 6');
    legacy.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY)');
    legacy.execute(
      'CREATE TABLE sale_items(id INTEGER PRIMARY KEY,unit_price INTEGER,quantity INTEGER)',
    );
    legacy.execute(
      'CREATE TABLE products (id INTEGER PRIMARY KEY, category TEXT NOT NULL)',
    );
    // Keep the legacy fixture structurally complete through schema v6 so
    // later settings/security migrations can preserve shop and receipt values.
    legacy.execute('CREATE TABLE users (id INTEGER PRIMARY KEY)');
    legacy.execute('''
      CREATE TABLE settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        shop_name TEXT NOT NULL,
        address TEXT NOT NULL DEFAULT '',
        receipt_footer TEXT NOT NULL DEFAULT '',
        printer TEXT,
        auto_print INTEGER NOT NULL DEFAULT 0 CHECK (auto_print IN (0, 1)),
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
    legacy.execute(
      "INSERT INTO settings (id, shop_name) VALUES (1, 'Legacy shop')",
    );
    legacy.execute("INSERT INTO products VALUES (1, ' tire ')");
    legacy.execute("INSERT INTO products VALUES (2, 'Tires')");
    legacy.execute("INSERT INTO products VALUES (3, 'Clutch Linings')");
    final db = AppDatabase(NativeDatabase.opened(legacy));
    addTearDown(db.close);

    final settings = await db
        .customSelect(
          'SELECT shop_name, auto_lock_minutes, language_code, store_template '
          'FROM settings WHERE id = 1',
        )
        .getSingle();
    expect(settings.read<String>('shop_name'), 'Legacy shop');
    expect(settings.read<int>('auto_lock_minutes'), 0);
    expect(settings.read<String>('language_code'), 'system');
    expect(settings.read<String>('store_template'), 'auto_motor_parts');

    final products = await db
        .customSelect(
          'SELECT p.category, p.category_id, c.name AS category_name '
          'FROM products p JOIN categories c ON c.id = p.category_id ORDER BY p.id',
        )
        .get();
    expect(products.map((row) => row.read<String>('category_name')), [
      'Tires and Wheels',
      'Tires and Wheels',
      'Clutch Linings',
    ]);
    expect(
      products[0].read<int>('category_id'),
      products[1].read<int>('category_id'),
    );
    expect(products[2].read<String>('category'), 'Clutch Linings');
    final report = await db
        .customSelect(
          'SELECT from_category, to_category, product_count '
          'FROM category_migration_log ORDER BY id',
        )
        .get();
    expect(report, hasLength(3));
    expect(report.first.read<String>('from_category'), ' tire ');
    expect(report.first.read<String>('to_category'), 'Tires and Wheels');
    expect(
      report
          .singleWhere(
            (row) => row.read<String>('from_category') == 'Clutch Linings',
          )
          .read<String>('to_category'),
      'Clutch Linings',
    );
    expect(
      report.map((row) => row.read<int>('product_count')),
      everyElement(1),
    );
  });

  test(
    'category creation is normalized, duplicate-safe, and admin-only',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var session = _admin;
      final categories = CategoryRepository(db, () => session, () {});
      expect(
        (await categories.list()).map((category) => category.name),
        defaultProductCategories,
      );

      final custom = await categories.create('  Custom Parts  ');
      expect(custom.name, 'Custom Parts');
      await expectLater(
        categories.create('custom parts'),
        throwsA(isA<InventoryException>()),
      );
      session = _cashier;
      expect(await categories.list(), hasLength(15));
      await expectLater(
        categories.create('Cashier Category'),
        throwsA(isA<InventoryException>()),
      );
      await expectLater(
        categories.rename(custom.id, 'Changed'),
        throwsA(isA<InventoryException>()),
      );
      expect(sessionRedirect(_cashier, '/settings/categories'), isNull);
    },
  );

  test(
    'hiding retains products and deletion with products is blocked',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final categories = CategoryRepository(db, () => _admin, () {});
      final inventory = InventoryRepository(db, () => _admin, () {});
      final category = await categories.findByName('Brakes');
      await inventory.save(
        Product.fromFields([
          'Brake Pad',
          'B-1',
          'Brakes',
          '10',
          '20',
          '2',
          '5',
        ]),
        reason: 'Initial stock',
      );
      await expectLater(
        categories.delete(category!.id),
        throwsA(
          isA<InventoryException>().having(
            (error) => error.message,
            'message',
            'Move 1 products first.',
          ),
        ),
      );
      await categories.setActive(category.id, false);
      expect(
        (await categories.list()).any((item) => item.id == category.id),
        isFalse,
      );
      expect((await inventory.list()).single.category, 'Brakes');
      expect(
        (await categories.list(includeInactive: true))
            .singleWhere((item) => item.id == category.id)
            .isActive,
        isFalse,
      );
    },
  );

  test('template application adds missing categories without changing existing data', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final categories = CategoryRepository(db, () => _admin, () {});
    final custom = await categories.create('Paint');
    await categories.setActive(custom.id, false);
    final before = await categories.list(includeInactive: true);

    await categories.applyStoreTemplate(StoreTemplate.hardware);

    final after = await categories.list(includeInactive: true);
    for (final category in before) {
      final preserved = after.singleWhere((value) => value.id == category.id);
      expect(preserved.name, category.name);
      expect(preserved.isActive, category.isActive);
      expect(preserved.isDefault, category.isDefault);
    }
    final paint = after.singleWhere((category) => category.id == custom.id);
    expect(paint.name, 'Paint');
    expect(paint.isActive, isFalse);
    expect(paint.isDefault, isFalse);
    expect(after.map((category) => category.name), contains('Hand Tools'));
    expect(after.where((category) => category.name == 'Paint'), hasLength(1));
    expect(
      (await db
              .customSelect('SELECT store_template FROM settings WHERE id = 1')
              .getSingle())
          .read<String>('store_template'),
      StoreTemplate.hardware.id,
    );
  });

  test('Excel import requires an unknown-category choice and supports both choices', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final inventory = InventoryRepository(db, () => _admin, () {});
    final customProduct = Product.fromFields([
      'Clutch Plate',
      'C-1',
      'Clutch Parts',
      '12.50',
      '20',
      '0',
      '5',
    ]);
    await expectLater(
      inventory.importProducts([customProduct]),
      throwsA(isA<InventoryException>()),
    );
    await inventory.importProducts([
      customProduct,
    ], unknownCategoryPolicy: UnknownCategoryPolicy.others);
    expect((await inventory.list()).single.category, 'Others');

    final newProduct = Product.fromFields([
      'Helmet Visor',
      'H-1',
      'Helmet Parts',
      '12.50',
      '20',
      '0',
      '5',
    ]);
    await inventory.importProducts([
      newProduct,
    ], unknownCategoryPolicy: UnknownCategoryPolicy.create);
    expect(
      (await inventory.list())
          .singleWhere((product) => product.barcode == 'H-1')
          .category,
      'Helmet Parts',
    );
  });

  test('inventory workbook includes the valid category reference sheet', () {
    final product = Product.fromFields([
      'Brake Pad',
      'B-1',
      'Brakes',
      '10',
      '20',
      '2',
      '5',
    ]);
    final workbook = Excel.decodeBytes(
      exportInventoryWorkbook(
        [product],
        categories: const [
          (name: 'Brakes', active: true),
          (name: 'Old category', active: false),
        ],
      ),
    );
    expect(
      workbook.tables.keys,
      containsAll(['Inventory', 'Categories', 'Stock 0-3']),
    );
    expect(workbook['Categories'].rows[1][0]?.value, TextCellValue('Brakes'));
    expect(workbook['Categories'].rows[2][1]?.value, TextCellValue('Hidden'));
  });

  test('inventory export labels follow the selected language', () {
    final workbook = Excel.decodeBytes(
      exportInventoryWorkbook(
        const [],
        categories: const [(name: 'Brake Parts', active: true)],
        languageCode: 'fil',
      ),
    );
    expect(
      workbook['Inventory'].rows.first[0]?.value,
      TextCellValue('Produkto'),
    );
    expect(
      workbook['Categories'].rows.first[0]?.value,
      TextCellValue('Kategorya'),
    );
    expect(workbook['Categories'].rows[1][1]?.value, TextCellValue('Aktibo'));
  });

  testWidgets('category picker searches and selects a category', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final categories = (await tester.runAsync(
      () => CategoryRepository(db, () => _admin, () {}).list(),
    ))!;
    var selected = '';
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Selected: $selected'),
                  FilledButton(
                    onPressed: () async {
                      final category = await showProductCategoryPicker(
                        context: context,
                        categories: categories,
                        onCreate: (name) => CategoryRepository(
                          db,
                          () => _admin,
                          () {},
                        ).create(name),
                      );
                      if (category != null) {
                        setState(() => selected = category.name);
                      }
                    },
                    child: const Text('Open picker'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pump(const Duration(milliseconds: 400));
    final search = find.byType(TextField).last;
    await tester.enterText(search, 'transmission');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Transmission and Drive'), findsOneWidget);
    expect(find.text('Tires and Wheels'), findsNothing);
    final resultRow = find.ancestor(
      of: find.text('Transmission and Drive'),
      matching: find.byType(ListTile),
    );
    expect(tester.getSize(resultRow).height, greaterThanOrEqualTo(56));
    await tester.tap(find.text('Transmission and Drive'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Selected: Transmission and Drive'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Inventory Stock filter combines with Category', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final inventory = InventoryRepository(db, () => _admin, () {});
    await tester.runAsync(() async {
      for (final fields in [
        ['Brake Pad', 'B-1', 'Brakes', '10', '20', '2', '5'],
        ['Brake Shoe', 'B-2', 'Brakes', '10', '20', '8', '5'],
        ['Air Filter', 'F-1', 'Filters', '10', '20', '1', '5'],
      ]) {
        await inventory.save(
          Product.fromFields(fields),
          reason: 'Initial stock',
        );
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sessionProvider.overrideWith(_AdminSession.new),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: InventoryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('inventory-stock-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Low stock'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('inventory-category-filter')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField).last, 'brakes');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Brakes'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Brake Pad'), findsOneWidget);
    expect(find.text('Brake Shoe'), findsNothing);
    expect(find.text('Air Filter'), findsNothing);
    expect(
      find.byKey(const ValueKey('inventory-active-category')),
      findsOneWidget,
    );
    expect(find.byTooltip('Clear category filter'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('inventory-category-filter')),
        matching: find.text('Brakes'),
      ),
      findsOneWidget,
    );
    expect(find.text('1 product'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear category filter'));
    await tester.pumpAndSettle();
    expect(find.text('2 products'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('inventory-active-category')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('archiving a category confirms how many products it affects', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = _ArchiveTestRepository(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sessionProvider.overrideWith(_CategoryTestSession.new),
          shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
          categoryRepositoryProvider.overrideWithValue(repository),
          allProductCategoriesProvider.overrideWith(
            (ref) async => const [
              ProductCategory(
                id: 1,
                name: 'Brakes',
                sortOrder: 0,
                isActive: true,
                isDefault: true,
                productCount: 3,
              ),
            ],
          ),
          categoryMigrationReportProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const CategoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hide category').first);
    await tester.pumpAndSettle();
    expect(find.text('Archive category?'), findsOneWidget);
    expect(find.textContaining('3 products remain'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.archivedId, isNull);

    await tester.tap(find.byTooltip('Hide category').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(repository.archivedId, 1);
    expect(tester.takeException(), isNull);
  });
}

class _CategoryTestSession extends SessionController {
  @override
  Session build() => _admin;
}

class _ArchiveTestRepository extends CategoryRepository {
  _ArchiveTestRepository(AppDatabase db) : super(db, () => _admin, () {});

  int? archivedId;

  @override
  Future<void> setActive(int id, bool active) async {
    if (!active) archivedId = id;
  }
}

class _AdminSession extends SessionController {
  @override
  Session build() => _admin;
}
