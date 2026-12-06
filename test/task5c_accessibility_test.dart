import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pos_mobile/core/config/app_language.dart';
import 'package:pos_mobile/core/config/store_template.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/router/app_router.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/core/widgets/docked_bottom_nav.dart';
import 'package:pos_mobile/core/widgets/settings_row.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/data/recovery_repository.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/expenses/data/expense_repository.dart';
import 'package:pos_mobile/features/expenses/domain/expense.dart';
import 'package:pos_mobile/features/inventory/data/category_repository.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/inventory_value.dart';
import 'package:pos_mobile/features/cashier/presentation/register_scan_feedback.dart';
import 'package:pos_mobile/core/widgets/app_fields.dart';
import 'package:pos_mobile/core/widgets/app_overlays.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/inventory/domain/product_category.dart';
import 'package:pos_mobile/features/printer/data/printer_repository.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/sales/presentation/sales_period_picker.dart';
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
  gross: 19000,
  itemDiscount: 0,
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
    await initializeDateFormatting();
    final loader = FontLoader(PosStyle.family)
      ..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final cashier in [true, false]) {
        testWidgets(
          'Home and Register at ${size.width.toInt()}px, $scale×, cashier $cashier',
          (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final semantics = tester.ensureSemantics();
            try {
              await _open(tester, '/home', size: size, cashier: cashier);
              expect(
                find.text('Ready for the next customer'),
                cashier ? findsOneWidget : findsNothing,
              );
              expect(
                find.text('Sales today'),
                cashier ? findsNothing : findsOneWidget,
              );
              expect(
                find.text('Est. profit today'),
                cashier ? findsNothing : findsOneWidget,
              );
              expect(
                find.text('Expenses today'),
                cashier ? findsNothing : findsOneWidget,
              );
              expect(
                find.text('Net after expenses'),
                cashier ? findsNothing : findsOneWidget,
              );
              await tester.tap(find.byTooltip('Low stock alerts'));
              await tester.pumpAndSettle();
              expect(find.text('Low stock alerts (1)'), findsOneWidget);
              expect(
                find.descendant(
                  of: find.byType(AppSheet),
                  matching: find.text('+ Stock'),
                ),
                cashier ? findsNothing : findsOneWidget,
              );
              await _guidelines(tester);
              await tester.tap(find.byTooltip('Close alerts'));
              await tester.pumpAndSettle();
              await _reveal(tester, find.text('New sale'));
              await tester.tap(find.text('New sale'));
              await tester.pumpAndSettle();
              expect(find.text('Cart is empty'), findsOneWidget);
              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              final search = find.byWidgetPredicate(
                (widget) =>
                    widget is TextField &&
                    widget.decoration?.hintText == 'Search name or barcode',
              );
              await tester.enterText(search, 'Oil');
              await tester.pumpAndSettle();
              await tester.tap(find.byTooltip('Add Oil Filter'));
              await tester.pumpAndSettle();
              await tester.tap(find.byKey(const ValueKey('edit-quantity-1')));
              await tester.pumpAndSettle();
              expect(find.text('Only 2 in stock'), findsOneWidget);
              final quantityField = find.descendant(
                of: find.byWidgetPredicate(
                  (widget) =>
                      widget is AppTextField && widget.label == 'Quantity',
                ),
                matching: find.byType(TextField),
              );
              await tester.enterText(quantityField, '2');
              await tester.pumpAndSettle();
              await tester.tap(find.text('Done'));
              await tester.pumpAndSettle();
              await tester.tap(find.text('Clear'));
              await tester.pumpAndSettle();
              expect(
                find.text('Remove 2 items from this cart?'),
                findsOneWidget,
              );
              await tester.tap(find.text('Cancel'));
              await tester.pumpAndSettle();
              await tester.tap(find.text('Pay P400.00'));
              await tester.pumpAndSettle();
              final cashField = find.descendant(
                of: find.byWidgetPredicate(
                  (widget) =>
                      widget is AppTextField && widget.label == 'Cash received',
                ),
                matching: find.byType(TextField),
              );
              await tester.enterText(cashField, '500');
              tester.view.viewInsets = const FakeViewPadding(bottom: 240);
              addTearDown(tester.view.resetViewInsets);
              await tester.pumpAndSettle();
              final confirm = find.widgetWithText(
                FilledButton,
                'Complete sale',
              );
              expect(
                tester.getRect(confirm).bottom,
                lessThanOrEqualTo(size.height - 240),
              );
              expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
              expect(find.text('P100.00'), findsOneWidget);
              expect(tester.takeException(), isNull);
            } finally {
              semantics.dispose();
            }
          },
        );
      }
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final locale in [AppLanguage.english, AppLanguage.filipino]) {
      for (final (name, path) in [
        ('home', '/home'),
        ('register', '/cashier'),
        ('inventory', '/inventory'),
        ('sales', '/sales'),
        ('settings', '/settings'),
      ]) {
        for (final cashier in [false, true]) {
          testWidgets(
            'R7 $name ${locale.code} golden at ${size.width.toInt()}px, cashier $cashier',
            (tester) async {
              tester.platformDispatcher.textScaleFactorTestValue = 1.3;
              addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue,
              );
              await _open(
                tester,
                path,
                size: size,
                cashier: cashier,
                language: locale,
                goldenDate: _day,
              );
              await expectLater(
                find.byType(PosApp),
                matchesGoldenFile(
                  'goldens/r7_${name}_${size.width.toInt()}_${cashier ? 'cashier' : 'admin'}_${locale.code}.png',
                ),
              );
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final (name, path) in [
      ('home', '/home'),
      ('register', '/cashier'),
      ('inventory', '/inventory'),
      ('sales', '/sales'),
      ('settings', '/settings'),
    ]) {
      for (final cashier in [false, true]) {
        testWidgets(
          'R6 $name golden at ${size.width.toInt()}px, cashier $cashier',
          (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = 1;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await _open(
              tester,
              path,
              size: size,
              cashier: cashier,
              goldenDate: _day,
            );
            await expectLater(
              find.byType(PosApp),
              matchesGoldenFile(
                'goldens/r6_${name}_${size.width.toInt()}_${cashier ? 'cashier' : 'admin'}.png',
              ),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets(
    'barcode feedback shows the added product or the admin correction action',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RegisterScanFeedback(
              message: 'Added: Oil Filter',
              details: 'P200.00 each · 1 in stock',
              added: true,
            ),
          ),
        ),
      );
      expect(find.text('Added: Oil Filter'), findsOneWidget);
      expect(find.text('P200.00 each · 1 in stock'), findsOneWidget);
      expect(find.text('Add product'), findsNothing);
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RegisterScanFeedback(
              message: 'Barcode 001 not found',
              added: false,
              onAddProduct: () => opened = true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add product'));
      expect(opened, isTrue);
    },
  );
  for (final (name, path) in [
    ('Home', '/home'),
    ('Cashier', '/cashier'),
    ('Inventory', '/inventory'),
    ('Sales', '/sales'),
    ('Expenses', '/expenses'),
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
        await tester.tap(find.text('Items sold'));
        await tester.pumpAndSettle();
        await _reveal(tester, find.text('Brake Pad').last);
        _foreground(tester, 'Brake Pad');
        await _guidelines(tester);
        await tester.tap(find.byKey(const ValueKey('sales-period-button')));
        await tester.pumpAndSettle();
        expect(find.text('Select period'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('sales-period-option-custom')),
        );
        await tester.pumpAndSettle();
        _foreground(tester, 'One date');
        _foreground(tester, 'Date range');
        await _guidelines(tester);
        await tester.tap(find.text('One date'));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await _guidelines(tester);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('sales-view-segmented-control')),
            matching: find.text('Expenses'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Inventory purchases are not expenses. Their cost is counted when the items are sold.',
          ),
          findsOneWidget,
        );
        await _guidelines(tester);
      }
      if (name == 'Settings') {
        final shopInfoRow = find.byWidgetPredicate(
          (widget) => widget is SettingsRow && widget.title == 'Shop info',
        );
        await tester.tap(shopInfoRow);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Address'), findsOneWidget);
        expect(find.text('Receipt footer'), findsNothing);
        await _guidelines(tester);
        final nameField = find.byType(TextField).first;
        var save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save'),
        );
        expect(save.onPressed, isNull);
        await tester.enterText(nameField, '');
        await tester.pumpAndSettle();
        save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save'),
        );
        expect(save.onPressed, isNull);
        await tester.enterText(nameField, 'Changed shop');
        await tester.pumpAndSettle();
        save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save'),
        );
        expect(save.onPressed, isNotNull);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();
        for (final row in [
          'Receipt settings',
          'Printer',
          'Auto-print receipt',
          'Backup and restore',
          'Security',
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
    ('Settings', '/settings'),
    ('Printer', '/settings/printer'),
    ('Backup and restore', '/settings/backup'),
    ('Shop info', '/settings/shop-info'),
    ('Receipt', '/settings/receipt'),
    ('Users', '/settings/users'),
    ('Security', '/settings/security'),
    ('Change PIN', '/settings/change-pin'),
    ('Categories', '/settings/categories'),
  ]) {
    testWidgets('$title fits the settings layout matrix', (tester) async {
      for (final size in [const Size(360, 800), const Size(412, 915)]) {
        for (final scale in [1.0, 1.3]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await _open(tester, path, size: size);
          if (path.endsWith('/printer')) {
            expect(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.text(title),
              ),
              findsOneWidget,
            );
            expect(find.text('No printer yet'), findsOneWidget);
            expect(find.text('Not connected'), findsOneWidget);
            expect(find.text('Connect a printer first'), findsOneWidget);
          } else if (path.endsWith('/shop-info') || path.endsWith('/receipt')) {
            expect(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.text(title),
              ),
              findsOneWidget,
            );
            expect(find.text('Save'), findsOneWidget);
            final save = tester.widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save'),
            );
            expect(save.onPressed, isNull);
            if (path.endsWith('/shop-info')) {
              expect(find.text('Shop name'), findsOneWidget);
              expect(find.text('Address'), findsOneWidget);
            }
          } else if (path.endsWith('/backup')) {
            expect(find.text('Backup protection'), findsOneWidget);
            expect(find.text('Save backup'), findsOneWidget);
            expect(find.text('Restore from file'), findsOneWidget);
          } else if (path.endsWith('/users')) {
            expect(
              find.text('Cashier accounts on this device.'),
              findsOneWidget,
            );
            expect(find.text('Add cashier'), findsOneWidget);
          } else if (path.endsWith('/security')) {
            expect(find.text('Auto-lock'), findsOneWidget);
            expect(find.text('Admin recovery'), findsOneWidget);
          } else if (path.endsWith('/change-pin')) {
            expect(find.text('Current PIN'), findsOneWidget);
            expect(find.text('Continue'), findsOneWidget);
          } else if (path.endsWith('/categories')) {
            expect(find.text('Active categories'), findsOneWidget);
            expect(find.text('Engine'), findsOneWidget);
          } else {
            expect(find.text(title), findsWidgets);
          }
          expect(tester.takeException(), isNull);
          await _guidelines(tester);
        }
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  for (final (title, path) in [
    ('Settings', '/settings'),
    ('Printer', '/settings/printer'),
    ('Change PIN', '/settings/change-pin'),
    ('Categories', '/settings/categories'),
  ]) {
    testWidgets('Cashier $title fits the settings layout matrix', (
      tester,
    ) async {
      for (final size in [const Size(360, 800), const Size(412, 915)]) {
        for (final scale in [1.0, 1.3]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await _open(tester, path, size: size, cashier: true);
          if (path == '/settings') {
            expect(find.text('Printer'), findsOneWidget);
            expect(find.text('Change PIN'), findsOneWidget);
            expect(find.text('Change user'), findsOneWidget);
            for (final hidden in [
              'Shop info',
              'Receipt settings',
              'Backup and restore',
              'Users',
              'Security',
              'Audit log',
              'Categories',
              'Auto-print receipt',
              'Home inventory value',
            ]) {
              expect(find.text(hidden), findsNothing, reason: hidden);
            }
          } else if (path.endsWith('/printer')) {
            expect(find.text('Find paired printers'), findsOneWidget);
            expect(find.text('Add / Pair printer'), findsNothing);
          } else if (path.endsWith('/change-pin')) {
            expect(find.text('Current PIN'), findsOneWidget);
          } else {
            expect(find.text('Engine'), findsOneWidget);
            expect(find.text('Add category'), findsNothing);
            expect(find.byTooltip('Move up'), findsNothing);
          }
          expect(tester.takeException(), isNull);
          await _guidelines(tester);
        }
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  testWidgets('cashiers cannot access receipt settings', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      tester,
      '/settings/receipt',
      size: const Size(360, 740),
      cashier: true,
    );
    expect(find.text('Receipt'), findsNothing);
    expect(find.text('Save'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
    await _guidelines(tester);
  });

  testWidgets('all Settings rows share the same icon and title positions', (
    tester,
  ) async {
    await _open(tester, '/settings');
    double? iconX;
    double? titleX;
    double? trailingRight;
    for (final title in [
      'Shop info',
      'Receipt settings',
      'Printer',
      'Auto-print receipt',
      'Backup and restore',
      'Security',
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
        expect(
          find.descendant(of: row, matching: find.text('Parts Shop')),
          findsOneWidget,
        );
      }
      if (title == 'Receipt settings') {
        expect(
          find.descendant(of: row, matching: find.text('58 mm · 1 copy')),
          findsOneWidget,
        );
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
      final context = tester.element(
        find.byKey(const ValueKey('sales-period-button-label')),
      );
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

  testWidgets('Sales filters stay compact at 360px and 1.3x text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, '/sales', size: const Size(360, 740));

    final header = find.byKey(const ValueKey('sales-filter-header'));
    expect(tester.getSize(header).height, lessThan(170));
    expect(
      tester
          .getSize(find.byKey(const ValueKey('sales-view-segmented-control')))
          .height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('sales-view-segmented-control')))
          .height,
      lessThanOrEqualTo(64),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('sales-period-button'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('sales-period-button-label')))
          .data,
      'Today',
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsNothing);
    await tester.tap(find.text('Items sold'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sales-view-segmented-control')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sales period presets update the report and remain selected', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, '/sales', size: const Size(360, 740));
    expect(find.text('P190.00'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('sales-period-button')));
    await tester.pumpAndSettle();
    expect(find.text('Select period'), findsOneWidget);
    final sheet = tester.getRect(find.byType(BottomSheet).last);
    final nav = tester.getRect(find.text('Home'));
    expect(sheet.top, lessThan(nav.bottom));
    await tester.tap(
      find.byKey(const ValueKey('sales-period-option-yesterday')),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('sales-period-button-label')))
          .data,
      'Yesterday',
    );
    expect(find.text('P150.00'), findsWidgets);
    await tester.tap(find.text('Items sold'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('sales-period-button-label')))
          .data,
      'Yesterday',
    );
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Brake Pad'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final cashier in [false, true]) {
        testWidgets('Inventory list layout matrix $size $scale $cashier', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final semantics = tester.ensureSemantics();
          try {
            await _open(tester, '/inventory', size: size, cashier: cashier);
            await _guidelines(tester);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await _reveal(tester, find.text('Oil Filter'));
            expect(find.text('Inventory'), findsWidgets);
            expect(
              find.byKey(const ValueKey('inventory-action-add')),
              cashier ? findsNothing : findsOneWidget,
            );
            expect(
              find.byKey(const ValueKey('inventory-action-more')),
              cashier ? findsNothing : findsOneWidget,
            );
            expect(
              find.text('Total cost'),
              cashier ? findsNothing : findsOneWidget,
            );
            expect(
              find.text('Cost P90.00'),
              cashier ? findsNothing : findsOneWidget,
            );
            expect(find.text('Discount'), findsNothing);
            expect(tester.takeException(), isNull);
          } finally {
            semantics.dispose();
          }
        });
      }
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final cashier in [false, true]) {
        testWidgets('Product details layout matrix $size $scale $cashier', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final semantics = tester.ensureSemantics();
          try {
            await _open(
              tester,
              '/inventory/product/1',
              size: size,
              cashier: cashier,
            );
            expect(find.text('Product details'), findsOneWidget);
            expect(
              find.text('Cost price'),
              cashier ? findsNothing : findsOneWidget,
            );
            expect(find.text('Discount'), findsNothing);
            await _reveal(tester, find.text('Stock history'));
            expect(find.text('No stock changes yet.'), findsOneWidget);
            if (cashier) {
              expect(find.text('Edit product'), findsNothing);
              expect(find.text('Delete or archive product'), findsNothing);
            } else {
              await _reveal(tester, find.text('Edit product'));
              expect(find.text('Delete or archive product'), findsOneWidget);
              expect(find.text('+ Stock'), findsOneWidget);
            }
            await _guidelines(tester);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            expect(tester.takeException(), isNull);
          } finally {
            semantics.dispose();
          }
        });
      }
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Product forms layout matrix $size $scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final semantics = tester.ensureSemantics();
        try {
          await _open(tester, '/inventory/add', size: size);
          expect(find.text('Add product'), findsOneWidget);
          expect(find.text('Parts Shop'), findsOneWidget);
          expect(find.text('Basics'), findsOneWidget);
          expect(find.text('Pricing'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('product-category-dropdown')),
            findsOneWidget,
          );
          await _reveal(tester, find.text('Stock'));
          expect(find.text('Stock'), findsOneWidget);
          expect(find.text('Discount'), findsNothing);
          expect(find.text('Save product'), findsOneWidget);
          await _guidelines(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          await _open(tester, '/inventory/edit/1', size: size);
          expect(find.text('Edit product'), findsOneWidget);
          expect(find.text('Save changes'), findsOneWidget);
          await _reveal(tester, find.text('Low stock alert at'));
          await _guidelines(tester);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      });
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Quick stock sheet layout matrix $size $scale', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final semantics = tester.ensureSemantics();
        try {
          await _open(tester, '/inventory', size: size);
          await _reveal(
            tester,
            find.byKey(const ValueKey('inventory-add-stock-1')),
          );
          await tester.tap(find.byKey(const ValueKey('inventory-add-stock-1')));
          await tester.pumpAndSettle();
          expect(find.text('Now: 2'), findsOneWidget);
          expect(find.text('2 → 7'), findsOneWidget);
          for (final label in ['+1', '+5', '+10', '+20']) {
            expect(find.text(label), findsOneWidget);
          }
          expect(find.text('Add 5 stock'), findsOneWidget);
          await _guidelines(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      });
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final cashier in [false, true]) {
        testWidgets('Category picker layout matrix $size $scale $cashier', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final semantics = tester.ensureSemantics();
          try {
            await _open(tester, '/inventory', size: size, cashier: cashier);
            await _reveal(
              tester,
              find.byKey(const ValueKey('inventory-category-filter')),
            );
            await tester.tap(
              find.byKey(const ValueKey('inventory-category-filter')),
            );
            await tester.pumpAndSettle();
            expect(find.text('Select category'), findsOneWidget);
            expect(find.text('Engine'), findsWidgets);
            expect(
              find.text('+ Add new category'),
              cashier ? findsNothing : findsOneWidget,
            );
            await _guidelines(tester);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            expect(tester.takeException(), isNull);
          } finally {
            semantics.dispose();
          }
        });
      }
    }
  }

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Excel import page layout matrix $size $scale', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final semantics = tester.ensureSemantics();
        try {
          await _open(tester, '/inventory/import', size: size);
          expect(find.text('Import Excel'), findsOneWidget);
          expect(find.text('Step 1 of 3 · Choose file'), findsOneWidget);
          expect(find.text('Choose Excel file'), findsOneWidget);
          expect(
            find.textContaining('Enter prices in pesos, e.g. 123.50'),
            findsOneWidget,
          );
          await _guidelines(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      });
    }
  }

  testWidgets(
    'Inventory value actions meet contrast and tap target guidelines',
    (tester) async {
      await _open(tester, '/inventory');
      expect(find.text('Total cost'), findsOneWidget);
      expect(find.text('P180.00'), findsOneWidget);
      await _guidelines(tester);
      await tester.tap(find.byTooltip('About inventory value'));
      await tester.pumpAndSettle();
      expect(find.text(inventoryValueExplanation), findsOneWidget);
      await _guidelines(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('View by category'));
      await tester.pumpAndSettle();
      final categorySheet = find.byType(AppSheet);
      expect(
        find.descendant(
          of: categorySheet,
          matching: find.text('1 product · 2 units'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: categorySheet, matching: find.text('P400.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: categorySheet, matching: find.text('P180.00')),
        findsOneWidget,
      );
      await _guidelines(tester);
    },
  );

  testWidgets('Inventory actions have compact icons and cashier restrictions', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, '/inventory', size: const Size(360, 740));
    for (final (key, label) in [
      ('inventory-action-add', 'Add product'),
      ('inventory-action-more', 'More inventory actions'),
    ]) {
      final finder = find.byKey(ValueKey(key));
      expect(finder, findsOneWidget);
      expect(tester.getSize(finder), const Size(48, 48));
      expect(find.byTooltip(label), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(
      find.byKey(const ValueKey('inventory-action-receive')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('inventory-action-import')), findsNothing);
    expect(find.byKey(const ValueKey('inventory-action-export')), findsNothing);
    await tester.tap(find.byTooltip('More inventory actions'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('inventory-action-receive')),
      findsOneWidget,
    );
    expect(find.text('Receive stock'), findsOneWidget);
    expect(find.text('Import Excel'), findsOneWidget);
    expect(find.text('Export Excel'), findsOneWidget);
    await _guidelines(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    tester.platformDispatcher.textScaleFactorTestValue = 1;
    await _open(tester, '/inventory', size: const Size(412, 915));
    for (final (key, label) in [
      ('inventory-action-add', 'Add product'),
      ('inventory-action-more', 'More inventory actions'),
    ]) {
      final finder = find.byKey(ValueKey(key));
      expect(finder, findsOneWidget);
      expect(tester.getSize(finder), const Size(48, 48));
      expect(find.byTooltip(label), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(
      find.byKey(const ValueKey('inventory-action-receive')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('inventory-action-import')), findsNothing);
    expect(find.byKey(const ValueKey('inventory-action-export')), findsNothing);

    await _reveal(tester, find.text('Oil Filter'));
    expect(find.text('Oil Filter'), findsOneWidget);
    expect(find.text('Engine · 001'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText(includePlaceholders: false).trim() ==
                '2 in stock · LOW',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText(includePlaceholders: false) == 'Min 5',
      ),
      findsOneWidget,
    );
    expect(find.text('P200.00'), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText(includePlaceholders: false) ==
                'Cost P90.00',
      ),
      findsOneWidget,
    );
    expect(find.text('+ Stock'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('inventory-product-open-1')));
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    expect(find.text('Delete or archive product'), findsOneWidget);
    expect(find.text('Cost price'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await _open(
      tester,
      '/inventory',
      cashier: true,
      size: const Size(360, 740),
    );
    for (final key in [
      'inventory-action-add',
      'inventory-action-receive',
      'inventory-action-more',
    ]) {
      expect(find.byKey(ValueKey(key)), findsNothing);
    }
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText(includePlaceholders: false) ==
                'Cost P90.00',
      ),
      findsNothing,
    );
    expect(find.text('+ Stock'), findsNothing);
    expect(find.text('Total cost'), findsNothing);
    expect(find.byTooltip('About inventory value'), findsNothing);
    expect(find.byTooltip('Export Excel'), findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Sales profit details are shown only to admins', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, '/sales', size: const Size(360, 740));
    expect(find.text('Est. profit'), findsOneWidget);
    expect(find.text('Margin'), findsOneWidget);
    final salesLabel = find.text('Sales');
    expect(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.header == true,
        ),
        matching: salesLabel,
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(DockedBottomNav), matching: salesLabel),
      findsOneWidget,
    );
    await _reveal(tester, find.text('Sales trend'));
    expect(find.text('Profit'), findsOneWidget);
    expect(find.byKey(const ValueKey('sales-export-button')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await _open(tester, '/sales', cashier: true, size: const Size(360, 740));
    expect(find.text('Est. profit'), findsNothing);
    expect(find.text('Profit'), findsNothing);
    expect(find.byKey(const ValueKey('sales-export-button')), findsNothing);
    expect(find.byTooltip('Export Excel'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cashier Sales shows only receipt and quantity views', (
    tester,
  ) async {
    await _open(tester, '/sales', cashier: true);
    expect(
      find.byKey(const ValueKey('sales-view-segmented-control')),
      findsNothing,
    );
    expect(find.text('Net sales'), findsNothing);
    expect(find.text('Expenses'), findsNothing);
    expect(find.text('Net after expenses'), findsNothing);
    expect(find.text('Receipt #14'), findsOneWidget);
    expect(find.text('Receipt #25'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '25');
    await tester.pumpAndSettle();
    expect(find.text('Receipt #14'), findsNothing);
    expect(find.text('Receipt #25'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('This month'), findsNothing);
    expect(find.text('All time'), findsNothing);
    expect(find.text('Pick date'), findsNothing);
    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Items sold'));
    await tester.pumpAndSettle();
    expect(find.text('Brake Pad'), findsOneWidget);
    expect(find.text('Brakes'), findsOneWidget);
    expect(find.text('3 units'), findsOneWidget);
    expect(find.textContaining(RegExp(r'P[0-9]')), findsNothing);
    expect(find.text('Most sold'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '002');
    await tester.pumpAndSettle();
    expect(find.text('Brake Pad'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'no match');
    await tester.pumpAndSettle();
    expect(find.text('Brake Pad'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('docked navigation reaches the bottom with both system insets', (
    tester,
  ) async {
    addTearDown(tester.view.resetViewPadding);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final bottomInset in [24.0, 48.0]) {
      tester.view.viewPadding = FakeViewPadding(bottom: bottomInset);
      await _open(tester, '/home', size: const Size(360, 800));
      final nav = find.byKey(const ValueKey('pos-docked-bottom-nav'));
      final rect = tester.getRect(nav);
      expect(rect.left, 0);
      expect(rect.right, 360);
      expect(rect.bottom, 800);
      expect(rect.height, 64 + bottomInset);
      final cashier = tester.getRect(find.byTooltip('Cashier'));
      final cashierLabel = tester.getRect(
        find.byKey(const ValueKey('pos-nav-cashier-label')),
      );
      expect(cashier.center.dx, 180);
      expect(cashier.top, lessThan(rect.top));
      expect(cashierLabel.bottom, lessThanOrEqualTo(rect.bottom));
      await _reveal(tester, find.text('Receipt #14'));
      expect(
        tester.getRect(find.text('Receipt #14')).bottom,
        lessThanOrEqualTo(rect.top),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('Shop info actions stay above the keyboard at 360px', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, '/settings/shop-info', size: const Size(360, 740));
    final name = find.byType(TextField).first;
    await tester.tap(name);
    await tester.enterText(name, 'Updated Parts Shop');
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Save')).bottom,
      lessThanOrEqualTo(tester.view.physicalSize.height - 240),
    );
    expect(tester.takeException(), isNull);
  });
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

Future<void> _open(
  WidgetTester tester,
  String path, {
  int buckets = 1,
  Size size = const Size(360, 960),
  bool cashier = false,
  AppLanguage language = AppLanguage.english,
  DateTime? goldenDate,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        inventoryDisplayProvider.overrideWith(
          (ref) async => (showOnHome: true, expanded: true),
        ),
        inventoryValueProvider.overrideWith((ref, _) {
          expect(
            cashier,
            isFalse,
            reason: 'Cashier must not load inventory value',
          );
          return const AsyncData(
            InventoryValue(
              cost: 18000,
              retail: 40000,
              products: 1,
              units: 2,
              categories: [
                (
                  name: 'Engine',
                  products: 1,
                  units: 2,
                  cost: 18000,
                  retail: 40000,
                ),
              ],
            ),
          );
        }),
        cashierSalesProvider.overrideWith(
          (ref, _) async => (
            transactions: [
              (
                id: _sale.id,
                createdAt: _sale.createdAt,
                cashier: _sale.cashier,
                quantity: 1,
                reversal: _sale.reversal,
              ),
              (
                id: 25,
                createdAt: _sale.createdAt,
                cashier: _sale.cashier,
                quantity: 2,
                reversal: null,
              ),
            ],
            items: [
              (
                name: 'Brake Pad',
                category: 'Brakes',
                barcode: '002',
                quantity: 3,
              ),
            ],
          ),
        ),
        expenseTotalProvider.overrideWith((ref, range) async => 100),
        expensesProvider.overrideWith(
          (ref, range) async => ExpensePage(
            5000,
            1,
            [
              ExpenseEntry(
                1,
                DateTime.now(),
                5000,
                1,
                'Supplies',
                'Ice',
                'Cashier',
                false,
              ),
            ],
            byCategory: [ExpenseCategoryTotal('Supplies', 5000)],
          ),
        ),
        sessionProvider.overrideWith(cashier ? _Cashier.new : _Admin.new),
        if (goldenDate != null)
          salesCalendarClockProvider.overrideWithValue(() => goldenDate),
        appLanguageProvider.overrideWith((ref) async => language),
        receiptLanguageProvider.overrideWith((ref) async => AppLanguage.system),
        storeTemplateProvider.overrideWith(
          (ref) async => StoreTemplate.autoMotorParts,
        ),
        printerRepositoryProvider.overrideWithValue(_DisconnectedPrinter()),
        printerStartupProvider.overrideWith((ref) async {}),
        printerConnectedProvider.overrideWith((ref) async => false),
        autoLockMinutesProvider.overrideWith((ref) async => 5),
        recoveryStatusProvider.overrideWith(
          (ref) async => const RecoveryStatus(saved: true),
        ),
        printerAutoPrintProvider.overrideWith((ref) async => false),
        shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
        loginUsersProvider.overrideWith(
          (ref) async => const [LoginUser(1, 'Admin')],
        ),
        shopInfoProvider.overrideWith(
          (ref) async =>
              (name: 'Parts Shop', address: 'Manila', phone: '', tin: ''),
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
        userAccountsProvider.overrideWith((ref) async => const []),
        adminAccountCountProvider.overrideWith(
          (ref) async => (total: 1, active: 1),
        ),
        inventoryProductsProvider.overrideWith((ref) async => const [_product]),
        inventoryPageProvider.overrideWith(
          (ref, query) async =>
              const InventoryPage(products: [_product], total: 1),
        ),
        homeLowStockProvider.overrideWith((ref) async => const [_product]),
        lowStockAlertsProvider.overrideWith((ref) async => const [_product]),
        stockHistoryProvider.overrideWith((ref, _) async => const []),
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
            adminProfit: cashier
                ? null
                : const AdminProfitSummary(
                    cost: 9000,
                    profit: 10000,
                    noCostItems: 0,
                    estimatedItems: 0,
                    transactions: {
                      14: AdminSaleProfit(
                        cost: 9000,
                        profit: 10000,
                        noCostItems: 0,
                      ),
                    },
                    buckets: [],
                  ),
          ),
        ),
        rangeSalesProvider.overrideWith((ref, range) async {
          final yesterday = nextDay(localDay(DateTime.now()), -1);
          final isYesterday =
              range.start == yesterday && range.end == yesterday;
          final total = isYesterday ? 15000 : 19000;
          final sale = (
            id: _sale.id,
            createdAt: _sale.createdAt,
            cashier: _sale.cashier,
            total: total,
            discount: _sale.discount,
            cash: _sale.cash,
            quantity: _sale.quantity,
            reversal: _sale.reversal,
            gross: total,
            itemDiscount: 0,
          );
          final profit = total - 9000;
          return RangeSalesReport(
            range: range,
            start: range.start ?? _day,
            transactions: [sale],
            items: [
              SoldItem(
                name: _item.name,
                barcode: _item.barcode,
                quantity: _item.quantity,
                amount: total,
                cost: 9000,
                sales: const [],
              ),
            ],
            total: total,
            count: 1,
            adminProfit: cashier
                ? null
                : AdminProfitSummary(
                    cost: 9000,
                    profit: profit,
                    noCostItems: 0,
                    estimatedItems: 0,
                    transactions: {
                      14: AdminSaleProfit(
                        cost: 9000,
                        profit: profit,
                        noCostItems: 0,
                      ),
                    },
                    buckets: [
                      for (var index = 0; index < buckets; index++)
                        (
                          start: nextDay(_day, index - buckets + 1),
                          cost: 0,
                          profit: index == buckets - 1 ? profit : 0,
                        ),
                    ],
                  ),
            buckets: List.generate(
              buckets,
              (index) => (
                start: nextDay(_day, index - buckets + 1),
                total: index == buckets - 1 ? total : 0,
                count: index == buckets - 1 ? 1 : 0,
              ),
            ),
          );
        }),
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

class _Cashier extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(2, 'Cashier'),
    role: UserRole.cashier,
    mustChangePin: false,
  );
}

class _DisconnectedPrinter implements PrinterRepository {
  @override
  bool get supported => true;

  @override
  Future<String?> configuredPrinterAddress() async => null;

  @override
  Future<bool> autoPrintEnabled() async => false;

  @override
  Future<List<BluetoothInfo>> paired({bool requestPermission = false}) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
