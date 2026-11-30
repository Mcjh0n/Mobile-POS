import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/auth/presentation/pin_screen.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';
import 'package:pos_mobile/main.dart';

void main() {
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
          sessionProvider.overrideWith(_SignedInCashier.new),
          shopNameProvider.overrideWith((ref) async => 'Parts Shop'),
          shopInfoProvider.overrideWith(
            (ref) async => (name: 'Parts Shop', address: '', footer: ''),
          ),
          loginUsersProvider.overrideWith(
            (ref) async => const [LoginUser(2, 'Cashier')],
          ),
          inventoryProductsProvider.overrideWith(
            (ref) async => [
              const Product(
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
    expect(find.text('Parts Shop'), findsOneWidget);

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
