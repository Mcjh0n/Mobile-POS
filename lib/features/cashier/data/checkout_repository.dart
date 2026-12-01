import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/admin_pin.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/stock_repository.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../sales/data/sales_repository.dart';
import '../domain/receipt.dart';

final checkoutRepositoryProvider = Provider<CheckoutRepository>((ref) {
  return CheckoutRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    () {
      ref.invalidate(inventoryProductsProvider, asReload: true);
      ref.invalidate(salesReportProvider);
      ref.invalidate(rangeSalesProvider);
    },
  );
});

class CheckoutRepository {
  CheckoutRepository(this._db, this._session, this._onSale);

  final AppDatabase _db;
  final Session? Function() _session;
  final void Function() _onSale;

  Future<Receipt> checkout(
    List<CartLine> cart, {
    required int discount,
    required int cash,
    String? adminPin,
    String? customer,
    String? vehicle,
  }) async {
    final session = _session();
    if (session == null || session.mustChangePin) {
      throw const CheckoutException('Please sign in to check out.');
    }
    final lines = List<CartLine>.of(cart);
    if (lines.isEmpty || discount < 0 || cash < 0) {
      throw const CheckoutException('Enter valid payment details.');
    }
    final approvalRequired = discount > 0 && !session.isAdmin;
    if (approvalRequired && !PinHash.isValid(adminPin ?? '')) {
      throw const CheckoutException('Enter a 4 to 6 digit admin PIN.');
    }

    final receipt = await _db.transaction(() async {
      _checkSession(session);
      if (approvalRequired) {
        final approval = await verifyAdminPin(_db, adminPin!);
        if (!approval.accepted) {
          throw CheckoutException(approval.message ?? 'Incorrect admin PIN.');
        }
      }

      final ids = <int>{};
      final validated = <({int id, ReceiptLine item, int? unitCost})>[];
      var subtotal = 0;
      for (final line in lines) {
        if (line.quantity < 1 || !ids.add(line.id)) {
          throw const CheckoutException('Invalid cart quantity.');
        }
        final product = await _db
            .customSelect(
              'SELECT name, price, cost, stock FROM products WHERE id = ? AND barcode = ? AND archived = 0',
              variables: [Variable(line.id), Variable(line.barcode)],
            )
            .getSingleOrNull();
        if (product == null) {
          throw const CheckoutException('A cart item is no longer available.');
        }
        final name = product.read<String>('name');
        final stock = product.read<int>('stock');
        final price = product.read<int>('price');
        final cost = product.read<int>('cost');
        if (stock < line.quantity || price != line.price) {
          throw CheckoutException(
            'Stock or price changed for $name. Review the cart.',
          );
        }
        if (price > (0x7fffffffffffffff - subtotal) ~/ line.quantity) {
          throw const CheckoutException('The cart total is too large.');
        }
        subtotal += price * line.quantity;
        validated.add((
          id: line.id,
          item: (name: name, price: price, quantity: line.quantity),
          unitCost: cost > 0 ? cost : null,
        ));
      }

      if (discount > subtotal) {
        throw const CheckoutException('Discount exceeds the subtotal.');
      }
      final total = subtotal - discount;
      if (cash < total) {
        throw const CheckoutException('Cash received is below the total.');
      }

      final settings = await _db
          .customSelect(
            'SELECT shop_name, address, receipt_footer, phone, tin, return_policy, '
            'paper_width, receipt_copies, show_cashier, show_customer, '
            'show_barcode, show_disclaimer FROM settings WHERE id = 1',
          )
          .getSingle();
      final createdAt = DateTime.now();
      final id = await _db.customInsert(
        'INSERT INTO sales (user_id, created_at, total, discount, cash_received, change) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable(session.user.id),
          Variable(createdAt.toUtc().toString().substring(0, 19)),
          Variable(total),
          Variable(discount),
          Variable(cash),
          Variable(cash - total),
        ],
      );
      final stocks = StockRepository(_db, _session);
      for (final line in validated) {
        final item = line.item;
        await _db.customStatement(
          'INSERT INTO sale_items (sale_id, product_id, product_name, quantity, unit_price, unit_cost, is_cost_estimated) '
          'VALUES (?, ?, ?, ?, ?, ?, 0)',
          [id, line.id, item.name, item.quantity, item.price, line.unitCost],
        );
        await stocks.deductSaleItem(id, line.id);
      }
      _checkSession(session);
      final receipt = Receipt(
        id: id,
        createdAt: createdAt,
        cashier: session.user.name,
        shopName: settings.read<String>('shop_name'),
        address: settings.read<String>('address'),
        footer: settings.read<String>('receipt_footer'),
        phone: settings.read<String>('phone'),
        tin: settings.read<String>('tin'),
        returnPolicy: settings.read<String>('return_policy'),
        customer: customer?.trim().isEmpty == true ? null : customer?.trim(),
        vehicle: vehicle?.trim().isEmpty == true ? null : vehicle?.trim(),
        paperWidth: settings.read<int>('paper_width'),
        copies: settings.read<int>('receipt_copies'),
        showCashier: settings.read<int>('show_cashier') == 1,
        showCustomer: settings.read<int>('show_customer') == 1,
        showBarcode: settings.read<int>('show_barcode') == 1,
        showDisclaimer: settings.read<int>('show_disclaimer') == 1,
        items: List.unmodifiable(validated.map((line) => line.item)),
        total: total,
        discount: discount,
        cash: cash,
      );
      await _db.customStatement(
        'UPDATE sales SET receipt_snapshot = ? WHERE id = ?',
        [receipt.encode(), id],
      );
      if (discount > 0) {
        await writeSessionAudit(
          _db,
          session,
          action: 'discount_applied',
          target: 'Receipt #$id',
          details: '$discount centavos',
        );
      }
      return receipt;
    });
    _onSale();
    return receipt;
  }

  void _checkSession(Session session) {
    if (!identical(session, _session())) {
      throw const CheckoutException('Your session changed.');
    }
  }
}

class CheckoutException implements Exception {
  const CheckoutException(this.message);

  final String message;
}
