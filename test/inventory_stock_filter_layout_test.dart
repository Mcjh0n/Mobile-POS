import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/inventory/presentation/inventory_screen.dart';
import 'package:pos_mobile/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final isCashier in [false, true]) {
        testWidgets(
          'Inventory fits ${size.width.toInt()}px at $scale×, cashier $isCashier',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final db = AppDatabase(NativeDatabase.memory());
            addTearDown(db.close);
            await tester.runAsync(() async {
              for (final (name, barcode, stock) in [
                ('Out of stock', 'O-0', 0),
                ('Low item', 'L-2', 2),
                ('Available item', 'A-20', 20),
              ]) {
                await db.customStatement(
                  'INSERT INTO products '
                  '(name,barcode,category,category_id,cost,price,stock,low_stock_level) '
                  'SELECT ?,?,?,id,1200,2000,?,5 FROM categories WHERE name = ?',
                  [name, barcode, 'Engine', stock, 'Engine'],
                );
              }
            });
            final semantics = tester.ensureSemantics();
            try {
              await tester.pumpWidget(
                ProviderScope(
                  overrides: [
                    databaseProvider.overrideWithValue(db),
                    sessionProvider.overrideWith(
                      isCashier ? _CashierSession.new : _AdminSession.new,
                    ),
                  ],
                  child: MaterialApp(
                    theme: buildAppTheme(),
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    home: const Scaffold(body: InventoryScreen()),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              await tester.scrollUntilVisible(
                find.byKey(const ValueKey('inventory-stock-filter')),
                300,
                scrollable: find.byType(Scrollable).first,
              );
              await tester.pumpAndSettle();
              await expectLater(tester, meetsGuideline(textContrastGuideline));
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
              expect(
                find.byKey(const ValueKey('inventory-stock-filter')),
                findsOneWidget,
              );
              expect(
                find.byKey(const ValueKey('inventory-category-filter')),
                findsOneWidget,
              );
              if (isCashier) {
                expect(
                  find.byKey(const ValueKey('inventory-action-add')),
                  findsNothing,
                );
                expect(
                  find.byKey(const ValueKey('inventory-action-more')),
                  findsNothing,
                );
                expect(find.textContaining('Cost'), findsNothing);
              } else {
                expect(
                  find.byKey(const ValueKey('inventory-action-add')),
                  findsOneWidget,
                );
                expect(
                  find.byKey(const ValueKey('inventory-action-more')),
                  findsOneWidget,
                );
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
