import 'package:drift/native.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/features/cashier/presentation/cashier_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/config/app_language.dart';
import 'package:pos_mobile/core/config/store_template.dart';
import 'package:pos_mobile/core/router/app_router.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/core/widgets/app_fields.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/auth/presentation/pin_screen.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/inventory/domain/product_category.dart';
import 'package:pos_mobile/features/inventory/data/category_repository.dart';
import 'package:pos_mobile/features/printer/data/printer_repository.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';
import 'package:pos_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader(PosStyle.family)
      ..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'));
    await loader.load();
  });
  testWidgets(
    'cart lines show full prices and the cart-wide discount still works',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_SignedInAdmin.new),
            databaseProvider.overrideWithValue(db),
            cashierSearchProvider.overrideWith(
              (ref, query) async => const [
                Product(
                  id: 1,
                  name: 'Pad',
                  barcode: '001',
                  category: 'Engine',
                  cost: 7500,
                  price: 8000,
                  stock: 2,
                  lowStockLevel: 0,
                ),
              ],
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: CashierScreen())),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Pad');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add Pad'));
      await tester.pumpAndSettle();
      expect(find.text('% Discount'), findsNothing);
      expect(find.text('P80.00 each'), findsOneWidget);
      expect(find.text('Pay P80.00'), findsOneWidget);
      await tester.tap(find.text('Add discount'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Percentage'));
      await tester.pumpAndSettle();
      await tester.enterText(_registerField('Percentage (%)'), '10');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Pay P72.00'), findsOneWidget);
      expect(find.text('P80.00 each'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(InputChip, 'Discount 10%'),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pay P80.00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('main screens fit a 360px display with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          printerStartupProvider.overrideWith((ref) async {}),
          printerConnectedProvider.overrideWith((ref) async => false),
          autoLockMinutesProvider.overrideWith((ref) async => 5),
          appLanguageProvider.overrideWith((ref) async => AppLanguage.english),
          storeTemplateProvider.overrideWith(
            (ref) async => StoreTemplate.autoMotorParts,
          ),
          receiptLanguageProvider.overrideWith(
            (ref) async => AppLanguage.system,
          ),
          productCategoriesProvider.overrideWith(
            (ref) async => const [
              ProductCategory(
                id: 1,
                name: 'Engine',
                sortOrder: 0,
                isActive: true,
                isDefault: true,
              ),
            ],
          ),
          allProductCategoriesProvider.overrideWith(
            (ref) async => const [
              ProductCategory(
                id: 1,
                name: 'Engine',
                sortOrder: 0,
                isActive: true,
                isDefault: true,
              ),
            ],
          ),
          categoryMigrationReportProvider.overrideWith((ref) async => const []),
          sessionProvider.overrideWith(_SignedInCashier.new),
          shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
          shopInfoProvider.overrideWith(
            (ref) async =>
                (name: 'Parts Shop', address: '', phone: '', tin: ''),
          ),
          receiptOptionsProvider.overrideWith(
            (ref) async => (
              paperWidth: 58,
              copies: 1,
              showCashier: true,
              showCustomer: true,
              showBarcode: true,
              showDisclaimer: false,
              footer: '',
              returnPolicy: '',
            ),
          ),
          loginUsersProvider.overrideWith(
            (ref) async => const [LoginUser(1, 'Admin')],
          ),
          inventoryProductsProvider.overrideWith(
            (ref) async => const [
              Product(
                id: 1,
                name: 'Oil filter with a long compatibility description for several motorcycle models',
                barcode: '001',
                category: 'Engine',
                price: 2000,
                stock: 1,
                lowStockLevel: 1,
              ),
            ],
          ),
          homeLowStockProvider.overrideWith(
            (ref) async => const [
              Product(
                id: 1,
                name: 'Oil filter with a long compatibility description for several motorcycle models',
                barcode: '001',
                category: 'Engine',
                price: 2000,
                stock: 1,
                lowStockLevel: 1,
              ),
            ],
          ),
          lowStockAlertsProvider.overrideWith(
            (ref) async => const [
              Product(
                id: 1,
                name: 'Oil filter with a long compatibility description for several motorcycle models',
                barcode: '001',
                category: 'Engine',
                price: 2000,
                stock: 1,
                lowStockLevel: 1,
              ),
            ],
          ),
          cashierSearchProvider.overrideWith(
            (ref, query) async => query.isEmpty
                ? const []
                : const [
                    Product(
                      id: 1,
                      name: 'Oil filter with a long compatibility description for several motorcycle models',
                      barcode: '001',
                      category: 'Engine',
                      price: 2000,
                      stock: 1,
                      lowStockLevel: 1,
                    ),
                  ],
          ),
          cashierSalesProvider.overrideWith(
            (ref, range) async => (
              transactions: const <CashierSaleTransaction>[],
              items: const <CashierSoldItem>[],
            ),
          ),
          salesReportProvider.overrideWith(
            (ref, period) async => SalesReport(
              period: period,
              transactions: const [],
              total: 0,
              count: 0,
              buckets: List.generate(
                7,
                (day) =>
                    (start: DateTime(2026, 11, day + 1), total: 0, count: 0),
              ),
            ),
          ),
          rangeSalesProvider.overrideWith(
            (ref, range) async => RangeSalesReport(
              range: range,
              start: range.end,
              transactions: const [],
              items: const [],
              buckets: [(start: range.end, total: 0, count: 0)],
              total: 0,
              count: 0,
            ),
          ),
        ],
        child: const PosApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PosApp)),
    );
    final router = container.read(routerProvider);
    for (final route in [
      '/home',
      '/inventory',
      '/sales',
      '/settings',
      '/cashier',
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: route);
    }
    router.go('/sales');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('sales-period-option-yesterday')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Items sold'));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Export Excel'), findsNothing);
    expect(tester.takeException(), isNull);
    router.go('/cashier');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Low stock alerts'));
    await tester.pumpAndSettle();
    expect(find.text('Low stock alerts (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    router.pop();
    container.read(sessionProvider.notifier).logout();
    await tester.pumpAndSettle();
    expect(find.byType(PinScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('register limits cart quantity and keeps the cart across tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          printerStartupProvider.overrideWith((ref) async {}),
          printerConnectedProvider.overrideWith((ref) async => false),
          autoLockMinutesProvider.overrideWith((ref) async => 5),
          appLanguageProvider.overrideWith((ref) async => AppLanguage.english),
          storeTemplateProvider.overrideWith(
            (ref) async => StoreTemplate.autoMotorParts,
          ),
          receiptLanguageProvider.overrideWith(
            (ref) async => AppLanguage.system,
          ),
          productCategoriesProvider.overrideWith(
            (ref) async => const [
              ProductCategory(
                id: 1,
                name: 'Engine',
                sortOrder: 0,
                isActive: true,
                isDefault: true,
              ),
            ],
          ),
          allProductCategoriesProvider.overrideWith(
            (ref) async => const [
              ProductCategory(
                id: 1,
                name: 'Engine',
                sortOrder: 0,
                isActive: true,
                isDefault: true,
              ),
            ],
          ),
          categoryMigrationReportProvider.overrideWith((ref) async => const []),
          sessionProvider.overrideWith(_SignedInCashier.new),
          shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
          shopInfoProvider.overrideWith(
            (ref) async =>
                (name: 'Parts Shop', address: '', phone: '', tin: ''),
          ),
          loginUsersProvider.overrideWith(
            (ref) async => const [
              LoginUser(1, 'Admin'),
              LoginUser(2, 'New Cashier'),
            ],
          ),
          receiptOptionsProvider.overrideWith(
            (ref) async => (
              paperWidth: 58,
              copies: 1,
              showCashier: true,
              showCustomer: true,
              showBarcode: true,
              showDisclaimer: false,
              footer: '',
              returnPolicy: '',
            ),
          ),
          inventoryProductsProvider.overrideWith(
            (ref) async => [
              const Product(
                id: 1,
                name: 'Oil Filter',
                barcode: '001',
                category: 'Engine',
                cost: 1250,
                price: 2000,
                stock: 1,
                lowStockLevel: 1,
              ),
            ],
          ),
          cashierSearchProvider.overrideWith(
            (ref, query) async => query.isEmpty
                ? const []
                : const [
                    Product(
                      id: 1,
                      name: 'Oil Filter',
                      barcode: '001',
                      category: 'Engine',
                      price: 2000,
                      stock: 1,
                      lowStockLevel: 1,
                    ),
                  ],
          ),
        ],
        child: const PosApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Parts Shop'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PosApp)),
    );
    final router = container.read(routerProvider);
    for (final (attempt, expected) in [
      ('/inventory/add?from=link', '/inventory'),
      ('/inventory/edit/1', '/inventory'),
      ('/inventory/import', '/inventory'),
      ('/settings/users', '/settings'),
      ('/settings/backup', '/settings'),
    ]) {
      router.go(attempt);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, expected);
      expect(find.textContaining('Cost: P12.50'), findsNothing);
      expect(find.text('Add product'), findsNothing);
      expect(find.text('Import Excel'), findsNothing);
      expect(find.text('Backup and restore'), findsNothing);
      expect(find.text('Users'), findsNothing);
    }
    router.go('/cashier');
    await tester.pumpAndSettle();

    // Products list is hidden by default until user searches.
    expect(find.text('Oil Filter'), findsNothing);
    expect(find.text('Cart is empty'), findsOneWidget);

    final searchField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Search name or barcode',
    );
    await tester.enterText(searchField, 'Oil');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Oil Filter'));
    await tester.pumpAndSettle();
    final increase = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == 'Increase quantity',
      ),
    );
    expect(increase.onPressed, isNull);
    expect(find.text('Only 1 in stock'), findsOneWidget);

    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.point_of_sale_outlined));
    await tester.pumpAndSettle();
    expect(find.text('P20.00 each'), findsOneWidget);

    // Apply a percentage discount via bottom sheet (admin PIN required for cashier).
    await tester.tap(find.text('Add discount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Percentage'));
    await tester.pumpAndSettle();
    await tester.enterText(_registerField('Percentage (%)'), '12.50');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    for (final digit in ['1', '2', '3', '4']) {
      final key = find.byKey(ValueKey('pin-key-$digit'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Approve'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Discount 12.50%'), findsOneWidget);
    expect(find.text('P17.50'), findsOneWidget);

    // Open pay sheet and verify change calculation.
    await tester.tap(find.text('Pay P17.50'));
    await tester.pumpAndSettle();
    await tester.enterText(_registerField('Cash received'), '20');
    await tester.pumpAndSettle();
    expect(find.text('P2.50'), findsOneWidget);
    Navigator.of(tester.element(find.text('Complete sale'))).pop();
    await tester.pumpAndSettle();

    router.go('/settings');
    await tester.pumpAndSettle();
    final settingsScroll = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .hitTestable()
        .first;
    await tester.scrollUntilVisible(
      find.text('Change user'),
      180,
      scrollable: settingsScroll,
    );
    await tester.drag(settingsScroll, const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change user'));
    await tester.pumpAndSettle();
    expect(find.text('The current cart will be cleared.'), findsOneWidget);
    await tester.tap(find.text('Keep cart'));
    await tester.pumpAndSettle();
    router.go('/cashier');
    await tester.pumpAndSettle();
    expect(find.text('P20.00 each'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove item'));
    await tester.pumpAndSettle();
    expect(find.text('Cart is empty'), findsOneWidget);

    await tester.enterText(searchField, 'Oil');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Oil Filter'));
    await tester.pumpAndSettle();
    router.go('/settings');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Change user'),
      180,
      scrollable: settingsScroll,
    );
    await tester.tap(find.text('Change user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard and change'));
    await tester.pumpAndSettle();
    expect(find.byType(PinScreen), findsOneWidget);
    final userChip = find.byKey(const ValueKey('login-account-2'));
    await tester.tap(userChip);
    await tester.pumpAndSettle();
    expect(find.text('New Cashier'), findsOneWidget);
    expect(
      find.ancestor(
        of: userChip,
        matching: find.byKey(const ValueKey<int?>(2)),
      ),
      findsOneWidget,
    );
  });

  group('Cashier Task 5E widget tests', () {
    Future<void> pumpCashier(
      WidgetTester tester, {
      List<Product> products = const [
        Product(
          id: 1,
          name: 'Spark Plug',
          barcode: '111222',
          category: 'Engine',
          price: 8000,
          stock: 10,
          lowStockLevel: 2,
        ),
        Product(
          id: 2,
          name: 'Brake Pad',
          barcode: '333444',
          category: 'Brakes',
          price: 15000,
          stock: 0,
          lowStockLevel: 2,
        ),
      ],
    }) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            printerStartupProvider.overrideWith((ref) async {}),
            printerConnectedProvider.overrideWith((ref) async => false),
            autoLockMinutesProvider.overrideWith((ref) async => 5),
            appLanguageProvider.overrideWith(
              (ref) async => AppLanguage.english,
            ),
            storeTemplateProvider.overrideWith(
              (ref) async => StoreTemplate.autoMotorParts,
            ),
            receiptLanguageProvider.overrideWith(
              (ref) async => AppLanguage.system,
            ),
            productCategoriesProvider.overrideWith(
              (ref) async => const [
                ProductCategory(
                  id: 1,
                  name: 'Engine',
                  sortOrder: 0,
                  isActive: true,
                  isDefault: true,
                ),
              ],
            ),
            allProductCategoriesProvider.overrideWith(
              (ref) async => const [
                ProductCategory(
                  id: 1,
                  name: 'Engine',
                  sortOrder: 0,
                  isActive: true,
                  isDefault: true,
                ),
              ],
            ),
            categoryMigrationReportProvider.overrideWith(
              (ref) async => const [],
            ),
            sessionProvider.overrideWith(_SignedInCashier.new),
            shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
            shopInfoProvider.overrideWith(
              (ref) async =>
                  (name: 'Parts Shop', address: '', phone: '', tin: ''),
            ),
            receiptOptionsProvider.overrideWith(
              (ref) async => (
                paperWidth: 58,
                copies: 1,
                showCashier: true,
                showCustomer: true,
                showBarcode: true,
                showDisclaimer: false,
                footer: '',
                returnPolicy: '',
              ),
            ),
            loginUsersProvider.overrideWith(
              (ref) async => const [LoginUser(2, 'Cashier')],
            ),
            inventoryProductsProvider.overrideWith((ref) async => products),
            cashierSearchProvider.overrideWith((ref, query) async {
              final normalized = query.toLowerCase();
              return products
                  .where(
                    (product) =>
                        product.name.toLowerCase().contains(normalized) ||
                        product.barcode.toLowerCase().contains(normalized),
                  )
                  .take(10)
                  .toList();
            }),
          ],
          child: const PosApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PosApp)),
      );
      container.read(routerProvider).go('/cashier');
      await tester.pumpAndSettle();
    }

    testWidgets('results hidden when search is empty and shown when typing', (
      tester,
    ) async {
      await pumpCashier(tester);
      expect(find.text('Spark Plug'), findsNothing);
      expect(find.text('Brake Pad'), findsNothing);
      expect(find.text('Cart is empty'), findsOneWidget);

      final searchField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Search name or barcode',
      );
      await tester.enterText(searchField, 'Spark');
      await tester.pumpAndSettle();

      expect(find.text('Spark Plug'), findsOneWidget);
      expect(find.text('10 in stock'), findsOneWidget);
    });

    testWidgets('typing in search does not rebuild the cart row', (
      tester,
    ) async {
      await pumpCashier(tester);
      final searchField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Search name or barcode',
      );
      await tester.enterText(searchField, 'Spark');
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add Spark Plug'));
      await tester.pumpAndSettle();

      final cartRow = find.byKey(const ValueKey('cart-1'));
      final before = tester.widget<Dismissible>(cartRow);
      await tester.enterText(searchField, 'Brake');
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();

      expect(find.text('Brake Pad'), findsOneWidget);
      expect(identical(before, tester.widget<Dismissible>(cartRow)), isTrue);
    });

    testWidgets('low-stock search result keeps the available count visible', (
      tester,
    ) async {
      await pumpCashier(
        tester,
        products: const [
          Product(
            id: 8,
            name: 'Low Filter',
            barcode: 'LOW001',
            category: 'Engine',
            price: 2500,
            stock: 2,
            lowStockLevel: 2,
          ),
        ],
      );
      final searchField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Search name or barcode',
      );
      await tester.enterText(searchField, 'Low');
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText(includePlaceholders: false) ==
                  ' 2 in stock · LOW',
        ),
        findsOneWidget,
      );
      expect(find.text('LOW'), findsNothing);
    });

    testWidgets('out-of-stock row cannot be added', (tester) async {
      await pumpCashier(tester);

      final searchField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Search name or barcode',
      );
      await tester.enterText(searchField, 'Brake');
      await tester.pumpAndSettle();

      expect(find.text('Brake Pad'), findsOneWidget);
      expect(find.text('Out of stock'), findsOneWidget);
      expect(find.byTooltip('Add Brake Pad'), findsNothing);

      await tester.tap(find.text('Brake Pad'));
      await tester.pumpAndSettle();
      expect(find.text('Cart is empty'), findsOneWidget);
    });

    testWidgets('Pay button is disabled when cart is empty', (tester) async {
      await pumpCashier(tester);

      final payButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pay P0.00'),
      );
      expect(payButton.onPressed, isNull);
    });

    testWidgets('change calculation shows short and valid change', (
      tester,
    ) async {
      await pumpCashier(tester);

      final searchField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Search name or barcode',
      );
      await tester.enterText(searchField, 'Spark');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add Spark Plug'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pay P80.00'));
      await tester.pumpAndSettle();

      final cashField = _registerField('Cash received');
      await tester.enterText(cashField, '50');
      await tester.pumpAndSettle();
      expect(find.text('Short by P30.00'), findsOneWidget);
      final confirmDisabled = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Complete sale'),
      );
      expect(confirmDisabled.onPressed, isNull);

      await tester.tap(find.text('P100'));
      await tester.pumpAndSettle();
      expect(find.text('P20.00'), findsOneWidget);
      final confirmEnabled = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Complete sale'),
      );
      expect(confirmEnabled.onPressed, isNotNull);
    });

    testWidgets(
      'pay sheet chips are readable at 360px with the keyboard open',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.view.resetViewInsets);
        await pumpCashier(tester);

        final searchField = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText == 'Search name or barcode',
        );
        await tester.enterText(searchField, 'Spark');
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Add Spark Plug'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pay P80.00'));
        await tester.pumpAndSettle();

        expect(find.byType(FilterChip), findsNWidgets(5));
        final cashField = _registerField('Cash received');
        await tester.enterText(cashField, '50');
        await tester.pumpAndSettle();
        expect(find.text('Short by P30.00'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Complete sale'),
              )
              .onPressed,
          isNull,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await tester.enterText(cashField, '100');
        await tester.pumpAndSettle();
        final p100 = find.ancestor(
          of: find.text('P100'),
          matching: find.byType(FilterChip),
        );
        expect(tester.widget<FilterChip>(p100).selected, isTrue);
        expect(tester.widget<FilterChip>(p100).selectedColor, PosStyle.blue);
        expect(
          (tester.widget<FilterChip>(p100).label as Text).style?.color,
          PosStyle.white,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Complete sale'));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('Complete sale')).bottom,
          lessThanOrEqualTo(tester.view.physicalSize.height - 240),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _SignedInAdmin extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
}

class _SignedInCashier extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(2, 'Cashier'),
    role: UserRole.cashier,
    mustChangePin: false,
  );
}

Finder _registerField(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is AppTextField && widget.label == label,
  ),
  matching: find.byType(TextField),
);
