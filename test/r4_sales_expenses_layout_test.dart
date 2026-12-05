import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/core/widgets/app_surfaces.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/expenses/data/expense_repository.dart';
import 'package:pos_mobile/features/expenses/domain/expense.dart';
import 'package:pos_mobile/features/expenses/presentation/expenses_screen.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/sales/presentation/sales_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final cashier in [false, true]) {
        testWidgets(
          'R4 Sales and Expenses fit ${size.width.toInt()}px at $scale×, cashier $cashier',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final semantics = tester.ensureSemantics();
            try {
              await tester.pumpWidget(_salesApp(cashier: cashier));
              await tester.pumpAndSettle();
              await _checkGuidelines(tester);
              expect(find.text('Parts Shop'), findsOneWidget);
              expect(tester.takeException(), isNull);

              await tester.tap(find.text('Items sold').first);
              await tester.pumpAndSettle();
              await _checkGuidelines(tester);
              expect(tester.takeException(), isNull);
              if (cashier) {
                expect(find.text('Net sales'), findsNothing);
                expect(find.text('Est. profit'), findsNothing);
                expect(find.textContaining(RegExp(r'P\d')), findsNothing);
              } else {
                expect(find.text('Top 5 best sellers'), findsOneWidget);
                await tester.tap(
                  find.descendant(
                    of: find.byKey(
                      const ValueKey('sales-view-segmented-control'),
                    ),
                    matching: find.text('Expenses'),
                  ),
                );
                await tester.pumpAndSettle();
                expect(
                  find.byKey(const ValueKey('sales-export-button')),
                  findsOneWidget,
                );
                expect(
                  find.byKey(const ValueKey('sales-period-button')),
                  findsOneWidget,
                );
                expect(
                  find.byKey(const ValueKey('sales-selected-period')),
                  findsOneWidget,
                );
                expect(find.text('Spending by category'), findsOneWidget);
                await _checkGuidelines(tester);
                expect(tester.takeException(), isNull);
              }

              await tester.pumpWidget(_expensesApp(cashier: cashier));
              await tester.pumpAndSettle();
              await _checkGuidelines(tester);
              expect(find.text('Parts Shop'), findsOneWidget);
              expect(find.text('Supplies'), findsWidgets);
              if (cashier) {
                expect(find.text('Spending by category'), findsNothing);
                expect(find.text('Expenses through'), findsNothing);
              } else {
                expect(find.text('Spending by category'), findsOneWidget);
                expect(find.text('P125.00'), findsNWidgets(3));
              }
              expect(tester.takeException(), isNull);
            } finally {
              semantics.dispose();
            }
          },
        );
      }
    }
  }
}

Future<void> _checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

Widget _salesApp({required bool cashier}) => _app(
  cashier: cashier,
  home: Scaffold(
    body: Column(
      children: [
        AppHeader(
          shop: 'Parts Shop',
          home: false,
          bottom: cashier ? null : const SalesViewSegmentedControl(),
        ),
        const Expanded(child: SalesScreen()),
      ],
    ),
  ),
);

Widget _expensesApp({required bool cashier}) =>
    _app(cashier: cashier, home: const ExpensesScreen());

Widget _app({required bool cashier, required Widget home}) {
  final today = DateUtils.dateOnly(DateTime.now());
  final entry = ExpenseEntry(
    1,
    today,
    12500,
    1,
    'Supplies',
    'Shop supplies',
    cashier ? 'Cashier' : 'Admin',
    false,
  );
  return ProviderScope(
    overrides: [
      sessionProvider.overrideWith(
        cashier ? _CashierSession.new : _AdminSession.new,
      ),
      shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
      rangeSalesProvider.overrideWith((ref, range) async => _report(range)),
      cashierSalesProvider.overrideWith((ref, range) async => _cashierSales()),
      expenseTotalProvider.overrideWith((ref, key) async => 12500),
      expensesProvider.overrideWith(
        (ref, key) async => ExpensePage(
          12500,
          1,
          [entry],
          byCategory: const [ExpenseCategoryTotal('Supplies', 12500)],
        ),
      ),
      ownExpensesTodayProvider.overrideWith((ref, page) async => [entry]),
    ],
    child: MaterialApp(theme: buildAppTheme(), home: home),
  );
}

RangeSalesReport _report(SalesRange range) {
  final now = DateTime.now();
  final day = DateUtils.dateOnly(now);
  final sale = (
    id: 14,
    createdAt: day.add(const Duration(hours: 13)),
    cashier: 'Cashier',
    total: 25000,
    discount: 0,
    gross: 25000,
    itemDiscount: 0,
    cash: 25000,
    quantity: 2,
    reversal: null,
  );
  return RangeSalesReport(
    range: range,
    start: range.start ?? day,
    transactions: [sale],
    items: [
      SoldItem(
        name: 'Brake Pad',
        barcode: '002',
        quantity: 2,
        amount: 25000,
        cost: 15000,
        sales: [
          (
            receiptId: sale.id,
            date: sale.createdAt,
            cashier: sale.cashier,
            quantity: sale.quantity,
            amount: sale.total,
          ),
        ],
      ),
    ],
    buckets: [(start: day, total: 25000, count: 1)],
    total: 25000,
    count: 1,
    adminProfit: AdminProfitSummary(
      cost: 15000,
      profit: 10000,
      noCostItems: 0,
      estimatedItems: 0,
      transactions: {
        14: AdminSaleProfit(cost: 15000, profit: 10000, noCostItems: 0),
      },
      buckets: [(start: day, cost: 15000, profit: 10000)],
    ),
    expenseBuckets: [(start: day, total: 12500, count: 1)],
  );
}

CashierSales _cashierSales() {
  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);
  return (
    transactions: [
      (
        id: 14,
        createdAt: today.add(const Duration(hours: 13)),
        cashier: 'Cashier',
        quantity: 2,
        reversal: null,
      ),
    ],
    items: [
      (name: 'Brake Pad', category: 'Brakes', barcode: '002', quantity: 2),
    ],
  );
}

class _AdminSession extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
}

class _CashierSession extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(2, 'Cashier'),
    role: UserRole.cashier,
    mustChangePin: false,
  );
}
