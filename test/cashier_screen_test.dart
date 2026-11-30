import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/router/app_router.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/auth/presentation/pin_screen.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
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
          sessionProvider.overrideWith(_SignedInCashier.new),
          shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
          shopInfoProvider.overrideWith(
            (ref) async => (name: 'Parts Shop', address: '', footer: ''),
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
    await tester.ensureVisible(find.text('Yesterday'));
    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();
    final dateLabel = find.textContaining(
      RegExp(r'^[A-Z][a-z]{2} \d{1,2}, \d{4}$'),
    );
    final selectedDate = tester.widget<Text>(dateLabel).data;
    await tester.ensureVisible(find.text('Items Sold'));
    await tester.tap(find.text('Items Sold'));
    await tester.pumpAndSettle();
    expect(find.text(selectedDate!), findsOneWidget);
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
          sessionProvider.overrideWith(_SignedInCashier.new),
          shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
          shopInfoProvider.overrideWith(
            (ref) async => (name: 'Parts Shop', address: '', footer: ''),
          ),
          loginUsersProvider.overrideWith(
            (ref) async => const [
              LoginUser(1, 'Admin'),
              LoginUser(2, 'New Cashier'),
            ],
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

    await tester.tap(find.byTooltip('Add Oil Filter'));
    await tester.pumpAndSettle();
    final increase = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == 'Increase quantity',
      ),
    );
    expect(increase.onPressed, isNull);

    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.point_of_sale_outlined));
    await tester.pumpAndSettle();
    expect(find.text('1 x P20.00'), findsOneWidget);

    final percentage = find.text('Percentage');
    await tester.ensureVisible(percentage);
    await tester.tap(percentage);
    await tester.pumpAndSettle();
    Finder field(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );
    await tester.enterText(field('Discount (%)'), '12.50');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(PosMoneyRow, 'Discount amount'), findsOneWidget);
    expect(find.text('P17.50'), findsOneWidget);
    await tester.ensureVisible(field('Cash received (P)'));
    await tester.enterText(field('Cash received (P)'), '20');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.widgetWithText(PosMoneyRow, 'Change / Sukli'),
        matching: find.text('P2.50'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change user'));
    await tester.pumpAndSettle();
    expect(find.text('The current cart will be cleared.'), findsOneWidget);
    await tester.tap(find.text('Keep cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.point_of_sale_outlined));
    await tester.pumpAndSettle();
    expect(find.text('1 x P20.00'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove item'));
    await tester.pumpAndSettle();
    expect(find.text('Scan or add a product to start a sale.'), findsOneWidget);

    await tester.tap(find.byTooltip('Add Oil Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard and change'));
    await tester.pumpAndSettle();
    expect(find.byType(PinScreen), findsOneWidget);
    final userField = find.byType(DropdownButtonFormField<int>);
    await tester.tap(userField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Cashier').last);
    await tester.pumpAndSettle();
    expect(find.text('New Cashier'), findsOneWidget);
  });
}

class _SignedInCashier extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(2, 'Cashier'),
    role: UserRole.cashier,
    mustChangePin: false,
  );
}
