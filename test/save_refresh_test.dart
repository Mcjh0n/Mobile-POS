import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/pin_hash.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/cashier/data/checkout_repository.dart';
import 'package:pos_mobile/features/inventory/data/inventory_repository.dart';
import 'package:pos_mobile/features/inventory/domain/product.dart';
import 'package:pos_mobile/features/sales/data/sales_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_report.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  const product = Product(
    name: 'Oil Filter',
    barcode: '001',
    category: 'Engine',
    cost: 1000,
    price: 2000,
    stock: 4,
    lowStockLevel: 1,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sessionProvider.overrideWith(_AdminSession.new),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  test('saving a product refreshes the active inventory provider', () async {
    final subscription = container.listen(inventoryProductsProvider, (_, _) {});
    await container.read(inventoryProductsProvider.future);
    await container
        .read(inventoryRepositoryProvider)
        .save(product, reason: 'Initial stock');
    final products = await container.read(inventoryProductsProvider.future);
    expect(products.single.barcode, '001');
    expect(subscription.read().requireValue.single.stock, 4);
  });

  test('saving shop info refreshes details and the header', () async {
    container.listen(shopInfoProvider, (_, _) {});
    container.listen(shopNameProvider, (_, _) {});
    container.listen(receiptOptionsProvider, (_, _) {});
    await container.read(shopInfoProvider.future);
    await container.read(shopNameProvider.future);
    await db.customStatement(
      "UPDATE settings SET receipt_footer = 'Parts Shop' WHERE id = 1",
    );
    const updated = (name: 'New Shop', address: 'Manila', phone: '', tin: '');
    await container.read(settingsRepositoryProvider).saveShop(updated);
    expect(await container.read(shopInfoProvider.future), updated);
    expect(await container.read(shopNameProvider.future), 'New Shop');
    expect(
      (await container.read(receiptOptionsProvider.future)).footer,
      'Parts Shop',
    );
  });

  test('saving receipt options refreshes the provider', () async {
    container.listen(receiptOptionsProvider, (_, _) {});
    final initial = await container.read(receiptOptionsProvider.future);
    await container.read(settingsRepositoryProvider).saveReceiptOptions((
      paperWidth: initial.paperWidth,
      copies: 2,
      showCashier: initial.showCashier,
      showCustomer: initial.showCustomer,
      showBarcode: initial.showBarcode,
      showDisclaimer: initial.showDisclaimer,
      footer: initial.footer,
      returnPolicy: initial.returnPolicy,
    ));
    expect((await container.read(receiptOptionsProvider.future)).copies, 2);
  });

  test('cashiers cannot save shop or receipt settings', () async {
    const cashier = Session(
      user: LoginUser(2, 'Cashier'),
      role: UserRole.cashier,
      mustChangePin: false,
    );
    final repository = SettingsRepository(db, () => cashier, () {});
    await expectLater(
      repository.saveShop((name: 'Blocked', address: '', phone: '', tin: '')),
      throwsA(isA<SettingsException>()),
    );
    await expectLater(
      repository.saveReceiptOptions((
        paperWidth: 58,
        copies: 1,
        showCashier: true,
        showCustomer: true,
        showBarcode: true,
        showDisclaimer: false,
        footer: '',
        returnPolicy: '',
      )),
      throwsA(isA<SettingsException>()),
    );
  });

  test('a new cashier is available at the next login', () async {
    final subscription = container.listen(loginUsersProvider, (_, _) {});
    expect(
      (await container.read(loginUsersProvider.future)).single.name,
      'Admin',
    );
    subscription.close();
    await container.read(settingsRepositoryProvider).addCashier('Ana', '8642');
    final session = container.read(sessionProvider.notifier);
    session.logout();
    final cashier = (await container.read(loginUsersProvider.future))
        .singleWhere((user) => user.name == 'Ana');
    expect((await session.login(cashier.id, '8642')).accepted, isTrue);
    expect(container.read(sessionProvider)?.role, UserRole.cashier);
    expect(container.read(sessionProvider)?.mustChangePin, isTrue);
  });

  test(
    'checkout and refund refresh the active stock and sales providers',
    () async {
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      await container
          .read(inventoryRepositoryProvider)
          .save(product, reason: 'Initial stock');
      final report = salesReportProvider(SalesPeriod.total);
      container.listen(inventoryProductsProvider, (_, _) {});
      container.listen(report, (_, _) {});
      final item = (await container.read(inventoryProductsProvider.future))
          .single;
      await container.read(report.future);
      final receipt = await container
          .read(checkoutRepositoryProvider)
          .checkout(
            [
              (
                id: item.id!,
                barcode: item.barcode,
                price: item.price,
                quantity: 1,
              ),
            ],
            discount: 0,
            cash: 2000,
          );
      expect(
        (await container.read(inventoryProductsProvider.future)).single.stock,
        3,
      );
      expect((await container.read(report.future)).total, 2000);
      final detail = saleDetailProvider(receipt.id);
      container.listen(detail, (_, _) {});
      await container.read(detail.future);
      await container
          .read(salesRepositoryProvider)
          .reverse(receipt.id, SaleReversal.refunded, '2468');
      expect(
        (await container.read(inventoryProductsProvider.future)).single.stock,
        4,
      );
      expect((await container.read(report.future)).total, 0);
      expect(
        (await container.read(detail.future)).sale.reversal,
        SaleReversal.refunded,
      );
    },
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
