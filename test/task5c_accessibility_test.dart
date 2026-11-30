import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/router/app_router.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/core/widgets/settings_row.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/printer/data/printer_repository.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';
import 'package:pos_mobile/main.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

final _day = DateTime(2026, 11, 30);
final SaleTransaction _sale = (
  id: 14,
  createdAt: _day.add(const Duration(hours: 13)),
  cashier: 'Cashier',
  total: 19000,
  cash: 20000,
  discount: 1000,
  quantity: 1,
  reversal: null,
);
final _item = SoldItem(
  name: 'Brake Pad',
  barcode: '002',
  quantity: 1,
  amount: 19000,
  cost: 9000,
  sales: const [],
);
const _product = Product(
  id: 1,
  name: 'Oil Filter',
  barcode: '001',
  category: 'Engine',
  stock: 2,
  lowStockLevel: 5,
  cost: 9000,
  price: 20000,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader(PosStyle.family)
      ..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'));
    await loader.load();
  });
  for (final (name, path) in [
    ('Home', '/home'),
    ('Cashier', '/cashier'),
    ('Inventory', '/inventory'),
    ('Sales', '/sales'),
    ('Settings', '/settings'),
    ('Login', '/login'),
  ]) {
    testWidgets('$name has readable text and labeled tap targets', (
      tester,
    ) async {
      await _open(tester, path);
      await _guidelines(tester);
      if (name == 'Home') {
        await _reveal(tester, find.text('Receipt #14'));
        _foreground(tester, 'Receipt #14');
        await _guidelines(tester);
        await tester.tap(find.byTooltip('Low stock alerts'));
        await tester.pumpAndSettle();
        await _guidelines(tester);
      }
      if (name == 'Cashier') {
        final search = find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Search name or barcode',
        );
        await tester.enterText(search, 'Oil');
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        _foreground(tester, 'Oil Filter');
        expect(find.text('001 · P200.00'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText(includePlaceholders: false) ==
                    ' 2 in stock · LOW',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Scan or search a product to start a sale.'),
          findsOneWidget,
        );
      }
      if (name == 'Sales') {
        await tester.tap(find.text('Items Sold'));
        await tester.pumpAndSettle();
        await _reveal(tester, find.text('Brake Pad').last);
        _foreground(tester, 'Brake Pad');
        await _guidelines(tester);
        await _reveal(tester, find.text('Pick date'));
        await tester.tap(find.text('Pick date'));
        await tester.pumpAndSettle();
        _foreground(tester, 'One date');
        _foreground(tester, 'Date range');
        await _guidelines(tester);
        await tester.tap(find.text('One date'));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await _guidelines(tester);
      }
      if (name == 'Settings') {
        await tester.tap(find.byTooltip('Edit shop info').hitTestable());
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await _guidelines(tester);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        for (final row in [
          'Printer',
          'Auto-print receipt',
          'Backup and restore',
          'Admin',
          'Users',
        ]) {
          await _reveal(tester, find.text(row).last);
          _foreground(tester, row);
        }
        await _guidelines(tester);
      }
    });
  }

  for (final (title, path) in [
    ('Bluetooth printer', '/settings/printer'),
    ('Backup and restore', '/settings/backup'),
  ]) {
    testWidgets(
      '$title fits 360px at 1.3x and meets accessibility guidelines',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(tester, path);
        expect(find.text(title), findsOneWidget);
        if (path.endsWith('/printer')) {
          expect(find.text('No paired printers found.'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        await _guidelines(tester);
      },
    );
  }

  testWidgets('all Settings rows share the same icon and title positions', (
    tester,
  ) async {
    await _open(tester, '/settings');
    double? iconX;
    double? titleX;
    double? trailingRight;
    for (final title in [
      'Shop info',
      'Printer',
      'Auto-print receipt',
      'Backup and restore',
      'Admin',
      'Users',
    ]) {
      final row = find.byWidgetPredicate(
        (widget) => widget is SettingsRow && widget.title == title,
      );
      await _reveal(tester, row);
      final icon = tester.widget<SettingsRow>(row).icon;
      final leading = find.descendant(of: row, matching: find.byIcon(icon));
      final label = find.descendant(of: row, matching: find.text(title));
      final left = tester.getTopLeft(leading).dx;
      final textLeft = tester.getTopLeft(label).dx;
      expect(left, closeTo(iconX ?? left, .01), reason: title);
      expect(textLeft, closeTo(titleX ?? textLeft, .01), reason: title);
      expect(textLeft - tester.getTopLeft(row).dx, SettingsRow.titleInset);
      iconX ??= left;
      titleX ??= textLeft;

      if (title == 'Shop info') {
        for (final field in ['Name', 'Address', 'Receipt footer']) {
          expect(
            tester
                .getTopLeft(
                  find.descendant(of: row, matching: find.text(field)),
                )
                .dx,
            textLeft,
          );
        }
      }
      if (title == 'Printer') {
        trailingRight = tester
            .getTopRight(
              find.descendant(
                of: row,
                matching: find.byIcon(Icons.chevron_right),
              ),
            )
            .dx;
      }
      if (title == 'Auto-print receipt') {
        expect(
          tester
              .getTopRight(
                find.descendant(of: row, matching: find.byType(Switch)),
              )
              .dx,
          closeTo(trailingRight!, .01),
        );
      }
    }
  });

  testWidgets(
    'chart fits 360px at capped 1.3x text with whole-peso ticks and scrolls long ranges',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(tester, '/sales', buckets: 10);
      final context = tester.element(find.text('Today'));
      expect(MediaQuery.textScalerOf(context).scale(20), closeTo(26, .01));
      await _reveal(tester, find.text('P50'));
      expect(find.text('P0.00'), findsNothing);
      expect(find.text('P100'), findsOneWidget);
      final zero = find.bySemanticsLabel('Nov 21, 2026, P0.00');
      expect(zero, findsOneWidget);
      final plot = find.ancestor(
        of: zero,
        matching: find.byType(SingleChildScrollView),
      );
      expect(plot, findsOneWidget);
      await tester.drag(plot, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _guidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

void _foreground(WidgetTester tester, String label) {
  final texts = find.descendant(
    of: find.text(label),
    matching: find.byType(RichText),
  );
  expect(texts, findsWidgets);
  for (final text in tester.widgetList<RichText>(texts)) {
    expect(text.text.style?.color, PosStyle.ink, reason: label);
  }
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    final vertical = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(target, 180, scrollable: vertical.first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String path, {int buckets = 1}) async {
  tester.view.physicalSize = const Size(360, 960);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith(_Admin.new),
        printerRepositoryProvider.overrideWithValue(_DisconnectedPrinter()),
        printerStartupProvider.overrideWith((ref) async {}),
        printerConnectedProvider.overrideWith((ref) async => false),
        printerAutoPrintProvider.overrideWith((ref) async => false),
        shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
        loginUsersProvider.overrideWith(
          (ref) async => const [LoginUser(1, 'Admin')],
        ),
        shopInfoProvider.overrideWith(
          (ref) async => (
            name: 'Parts Shop',
            address: 'Manila',
            footer: 'Salamat',
            phone: '',
            tin: '',
          ),
        ),
        receiptOptionsProvider.overrideWith(
          (ref) async => (
            paperWidth: 58,
            copies: 1,
            showCashier: true,
            showCustomer: true,
            showBarcode: true,
            showDisclaimer: false,
            footer: 'Salamat',
            returnPolicy: '',
          ),
        ),
        inventoryProductsProvider.overrideWith((ref) async => const [_product]),
        cashierSearchProvider.overrideWith(
          (ref, query) async => query.isEmpty
              ? const []
              : query.toLowerCase() == 'oil'
              ? const [_product]
              : const [],
        ),
        salesReportProvider.overrideWith(
          (ref, period) async => SalesReport(
            period: period,
            transactions: [_sale],
            buckets: const [],
            total: 19000,
            count: 1,
          ),
        ),
        rangeSalesProvider.overrideWith(
          (ref, range) async => RangeSalesReport(
            range: range,
            start: _day,
            transactions: [_sale],
            items: [_item],
            total: 19000,
            count: 1,
            buckets: List.generate(
              buckets,
              (index) => (
                start: nextDay(_day, index - buckets + 1),
                total: index == buckets - 1 ? 19000 : 0,
                count: index == buckets - 1 ? 1 : 0,
              ),
            ),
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
  if (path == '/login') container.read(sessionProvider.notifier).logout();
  container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
}

class _Admin extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
}

class _DisconnectedPrinter implements PrinterRepository {
  @override
  bool get supported => true;

  @override
  Future<bool> autoPrintEnabled() async => false;

  @override
  Future<List<BluetoothInfo>> paired({bool requestPermission = false}) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
