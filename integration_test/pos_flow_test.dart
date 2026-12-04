import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos_mobile/core/router/app_router.dart';
import 'package:pos_mobile/core/widgets/app_fields.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/backup/data/backup_repository.dart';
import 'package:pos_mobile/features/cashier/domain/receipt.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/presentation/product_editor.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';
import 'package:pos_mobile/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android POS workflow in the isolated test app', (tester) async {
    expect(
      const bool.fromEnvironment('POS_DEVICE_TEST'),
      isTrue,
      reason: 'Run this test only in the dedicated Android test install.',
    );
    app.main();
    await _waitFor(tester, () {
      final button = find.widgetWithText(OutlinedButton, '1');
      return button.evaluate().isNotEmpty &&
          tester.widget<OutlinedButton>(button).onPressed != null;
    });
    var container = _container(tester);
    await _pin(tester, '1111', 'Log in');
    await _waitFor(
      tester,
      () => find.text('Incorrect PIN. Try again.').evaluate().isNotEmpty,
    );
    await _pin(tester, '1234', 'Log in');
    await _waitFor(
      tester,
      () => find.text('Change your PIN').evaluate().isNotEmpty,
    );
    await _pin(tester, '2468', 'Continue');
    await _pin(tester, '2468', 'Save PIN');
    await _waitFor(
      tester,
      () => container.read(sessionProvider)?.isAdmin == true,
    );
    await tester.pumpAndSettle();

    await _tap(tester, find.byIcon(Icons.inventory_2_outlined));
    await _tap(tester, find.text('Add product').first);
    for (final (label, value) in [
      ('Name', 'Test oil filter'),
      ('Barcode', '00123'),
      ('Category', 'Engine'),
      ('Cost (P)', '10.50'),
      ('Selling price (P)', '24.25'),
      ('Stock', '5'),
      ('Low stock alert at', '1'),
    ]) {
      await _text(tester, label, value);
    }
    await _tap(tester, find.text('Save product'));
    await _waitFor(
      tester,
      () =>
          find.text('Test oil filter').evaluate().isNotEmpty &&
          find.byType(ProductEditor).evaluate().isEmpty,
    );
    final inventory = container.read(inventoryRepositoryProvider);
    final item = (await inventory.list()).single;
    expect(item.price, 2425);
    expect(item.stock, 5);
    expect(item.cost, 1050);
    await _tap(tester, find.byIcon(Icons.point_of_sale_outlined));
    await _tap(tester, find.byTooltip('Add Test oil filter'));
    await _tap(tester, find.byTooltip('Increase quantity'));
    await _text(tester, 'Cash received', '50');
    await _tap(tester, find.text('Pay'));
    await _waitFor(
      tester,
      () => find.text('Payment complete').evaluate().isNotEmpty,
    );
    expect(find.text('P1.50'), findsOneWidget);
    expect((await inventory.list()).single.stock, 3);
    await _tap(tester, find.text('Skip'));

    await _tap(tester, find.byIcon(Icons.receipt_long_outlined).last);
    await _waitFor(
      tester,
      () => find.text('1 completed transaction').evaluate().isNotEmpty,
    );
    for (final period in ['Last 7 days', 'This month', 'All time', 'Today']) {
      await _tap(tester, find.text(period));
      await _waitFor(
        tester,
        () => find.text('1 completed transaction').evaluate().isNotEmpty,
      );
    }
    await _tap(tester, find.text('Receipt #1'));
    await _waitFor(
      tester,
      () => find.text('Refund sale').evaluate().isNotEmpty,
    );
    await _tap(tester, find.text('Refund sale'));
    await _text(tester, 'Admin PIN', '2468');
    await _tap(tester, find.text('Approve'));
    await _waitFor(tester, () => find.text('Refunded').evaluate().isNotEmpty);
    expect((await inventory.list()).single.stock, 5);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await _tap(tester, find.byIcon(Icons.settings_outlined));
    await _waitFor(
      tester,
      () => find.byTooltip('Edit shop info').evaluate().isNotEmpty,
    );
    await _tap(tester, find.byTooltip('Edit shop info'));
    await _text(tester, 'Shop name', 'Device Test Parts');
    await _text(tester, 'Address', 'Test Address');
    await _text(tester, 'Receipt footer', 'Salamat!');
    await _tap(tester, find.text('Save'));
    await _waitFor(
      tester,
      () => find.text('Device Test Parts').evaluate().isNotEmpty,
    );
    await _tap(tester, find.text('Users'));
    await _tap(tester, find.text('Add cashier'));
    await _text(tester, 'Cashier name', 'Test Cashier');
    await _text(tester, 'Temporary PIN', '8642');
    await _tap(tester, find.text('Save'));
    await _waitFor(
      tester,
      () => find.text('Test Cashier').evaluate().isNotEmpty,
    );
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    final backup = container.read(backupRepositoryProvider);
    final snapshot = await backup.createBackup();
    final settings = container.read(settingsRepositoryProvider);
    await settings.saveShop((
      name: 'Temporary change',
      address: '',
      phone: '',
      tin: '',
    ));
    await backup.restore(snapshot, '2468');
    container.read(restartPosProvider)();
    await _waitFor(
      tester,
      () =>
          find.text('Device Test Parts').evaluate().isNotEmpty &&
          find.text('Test Cashier').evaluate().isNotEmpty,
    );
    container = _container(tester);
    await _tap(tester, find.text('Test Cashier').last);
    await _pin(tester, '8642', 'Log in');
    await _waitFor(
      tester,
      () => find.text('Change your PIN').evaluate().isNotEmpty,
    );
    await _pin(tester, '7531', 'Continue');
    await _pin(tester, '7531', 'Save PIN');
    await _waitFor(
      tester,
      () => container.read(sessionProvider)?.mustChangePin == false,
    );
    await tester.pumpAndSettle();

    final router = container.read(routerProvider);
    router.go('/inventory/import');
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/inventory');
    expect(find.text('Add product'), findsNothing);
    final cashierItem =
        (await container.read(inventoryRepositoryProvider).list()).single;
    expect(cashierItem.cost, isNull);
    expect(cashierItem.stock, 5);
    final sales = container.read(salesRepositoryProvider);
    await expectLater(
      sales.exportExcel(SalesPeriod.total),
      throwsA(isA<SalesException>()),
    );
    expect(
      () => container.read(backupRepositoryProvider).createBackup(),
      throwsA(isA<BackupException>()),
    );
    final checkout = container.read(checkoutRepositoryProvider);
    final cart = <CartLine>[
      (id: cashierItem.id!, barcode: '00123', price: 2425, quantity: 1),
    ];
    await expectLater(
      checkout.checkout(cart, discount: 100, cash: 2500, adminPin: '7531'),
      throwsA(isA<CheckoutException>()),
    );
    final sale = await checkout.checkout(
      cart,
      discount: 100,
      cash: 2500,
      adminPin: '2468',
    );
    expect(sale.total, 2325);
    expect(sale.change, 175);
    expect(
      (await sales.cashierSales(SalesRange(null, DateTime.now()))).transactions
          .where((sale) => sale.reversal == null),
      hasLength(1),
    );
  }, timeout: const Timeout(Duration(minutes: 6)));
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(app.PosApp)));

Future<void> _waitFor(WidgetTester tester, bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 30));
  while (!ready() && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(ready(), isTrue, reason: 'The expected app state did not load.');
}

Future<void> _pin(WidgetTester tester, String pin, String action) async {
  for (final digit in pin.split('')) {
    await _tap(tester, find.widgetWithText(OutlinedButton, digit));
  }
  await _tap(tester, find.widgetWithText(FilledButton, action));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _reveal(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _text(WidgetTester tester, String label, String value) async {
  final shared = find.byWidgetPredicate(
    (widget) => widget is AppTextField && widget.label == label,
  );
  final field = shared.evaluate().isNotEmpty
      ? find.descendant(of: shared, matching: find.byType(TextField))
      : find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.labelText == label,
        );
  await _reveal(tester, field);
  await tester.enterText(field, value);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    final scrollables = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(finder, 180, scrollable: scrollables.first);
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}
