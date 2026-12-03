import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/expenses/presentation/expenses_screen.dart';
import 'package:pos_mobile/features/home/presentation/home_screen.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';
import 'package:pos_mobile/features/sales/presentation/sales_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('peso amount formatter rejects invalid and overlong input', () {
    const old = TextEditingValue.empty;
    final formatter = PesoAmountInputFormatter();

    TextEditingValue formatted(String value) =>
        formatter.formatEditUpdate(old, TextEditingValue(text: value));

    for (final value in ['0', '0.5', '12.34', '123456789']) {
      expect(formatted(value).text, value);
    }
    for (final value in [
      '01',
      '1234567890',
      '12.345',
      '-2',
      '1,5',
      '1 2',
      'peso',
    ]) {
      expect(formatted(value).text, isEmpty, reason: 'Rejected $value');
    }
  });

  testWidgets(
    'Home and Expenses have readable text and 48px actions; sheet teardown and duplicate saves are safe',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() => db.customSelect('SELECT 1').get());
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final today = DateUtils.dateOnly(DateTime.now());
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: HomeScreen()),
          ),
          GoRoute(path: '/expenses', builder: (_, _) => const ExpensesScreen()),
          GoRoute(
            path: '/sales',
            builder: (_, _) =>
                _SalesExpensesHarness(range: SalesRange(today, today)),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sessionProvider.overrideWith(_SignedInAdmin.new),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await _pumpUntil(
        tester,
        () =>
            find.byType(HomeScreen).evaluate().isNotEmpty &&
            find.text('Add expense').evaluate().isNotEmpty,
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      final homeButtons = [
        find.widgetWithText(FilledButton, 'New sale'),
        find.widgetWithText(OutlinedButton, 'Add expense'),
      ];
      for (final finder in homeButtons) {
        expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
      }

      // Home quick action opens the dedicated Expenses screen.
      await tester.tap(find.widgetWithText(OutlinedButton, 'Add expense'));
      await tester.pumpAndSettle();
      expect(find.text('Expenses'), findsWidgets);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Exercise category selection, Save with the keyboard visible, and a
      // duplicate Save callback. The repository should receive one write.
      await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.enterText(find.byType(TextField).first, '150.00');
      await tester.pump();
      await tester.tap(find.text('Choose category'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Rent');
      await tester.pump();
      await tester.tap(find.text('Rent').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      final save = find.widgetWithText(FilledButton, 'Save');
      final saveAction = tester.widget<FilledButton>(save).onPressed!;
      saveAction();
      saveAction();
      await tester.pumpAndSettle();
      await _waitForExpenseCount(tester, db, 1);
      expect(tester.takeException(), isNull);

      // Sales > Expenses uses the same sheet. Changing tabs while its form is
      // open unmounts the page; closing the sheet must not use that context.
      router.go('/sales');
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(tester.element(find.byType(_SalesExpensesHarness)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Expenses').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.enterText(find.byType(TextField).first, '8.00');
      await tester.pump();
      router.go('/home');
      await tester.pumpAndSettle();
      await tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .maybePop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

class _SalesExpensesHarness extends ConsumerWidget {
  const _SalesExpensesHarness({required this.range});

  final SalesRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Column(
      children: [
        const SalesViewSegmentedControl(),
        Expanded(
          child: ref.watch(salesItemsViewProvider) == 2
              ? ExpensesScreen(range: range, embedded: true)
              : const Center(child: Text('Transactions')),
        ),
      ],
    ),
  );
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (!ready() && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(ready(), isTrue);
}

Future<void> _waitForExpenseCount(
  WidgetTester tester,
  AppDatabase db,
  int expected,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (DateTime.now().isBefore(deadline)) {
    final row = (await tester.runAsync(
      () => db.customSelect('SELECT COUNT(*) AS n FROM expenses').getSingle(),
    ))!;
    if (row.read<int>('n') == expected) return;
    await tester.pump(const Duration(milliseconds: 50));
  }
  fail('Expected $expected expense rows.');
}

class _SignedInAdmin extends SessionController {
  @override
  Session build() => const Session(
    user: LoginUser(1, 'Admin'),
    role: UserRole.admin,
    mustChangePin: false,
  );
}
