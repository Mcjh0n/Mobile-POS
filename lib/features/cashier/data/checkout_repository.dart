import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/stock_repository.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../domain/receipt.dart';

final checkoutRepositoryProvider = Provider<CheckoutRepository>((ref) {
  return CheckoutRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    () => ref.invalidate(inventoryProductsProvider),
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
      throw const CheckoutException('Enter the four-digit admin PIN.');
    }

    final receipt = await _db.transaction(() async {
      _checkSession(session);
      if (approvalRequired && !await _verifyAdminPin(adminPin!)) {
        throw const CheckoutException('Incorrect admin PIN.');
      }

      final ids = <int>{};
      final validated = <({int id, int stock, ReceiptLine item})>[];
      var subtotal = 0;
      for (final line in lines) {
        if (line.quantity < 1 || !ids.add(line.id)) {
          throw const CheckoutException('Invalid cart quantity.');
        }
        final product = await _db
            .customSelect(
              'SELECT name, price, stock FROM products WHERE id = ? AND barcode = ?',
              variables: [Variable(line.id), Variable(line.barcode)],
            )
            .getSingleOrNull();
        if (product == null) {
          throw const CheckoutException('A cart item is no longer available.');
        }
        final name = product.read<String>('name');
        final stock = product.read<int>('stock');
        final price = product.read<int>('price');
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
          stock: stock,
          item: (name: name, price: price, quantity: line.quantity),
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
            'SELECT shop_name, address, receipt_footer FROM settings WHERE id = 1',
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
      final stocks = StockRepository(_db);
      for (final line in validated) {
        final item = line.item;
        await _db.customStatement(
          'INSERT INTO sale_items (sale_id, product_id, product_name, quantity, unit_price) '
          'VALUES (?, ?, ?, ?, ?)',
          [id, line.id, item.name, item.quantity, item.price],
        );
        await stocks.changeStock(
          line.id,
          item.name,
          line.stock,
          line.stock - item.quantity,
          session.user.id,
          'Sale #$id',
        );
      }
      _checkSession(session);
      return Receipt(
        id: id,
        createdAt: createdAt,
        cashier: session.user.name,
        shopName: settings.read<String>('shop_name'),
        address: settings.read<String>('address'),
        footer: settings.read<String>('receipt_footer'),
        items: List.unmodifiable(validated.map((line) => line.item)),
        total: total,
        discount: discount,
        cash: cash,
      );
    });
    _onSale();
    return receipt;
  }

  void _checkSession(Session session) {
    if (!identical(session, _session())) {
      throw const CheckoutException('Your session changed.');
    }
  }

  Future<bool> _verifyAdminPin(String pin) async {
    final admins = await _db
        .customSelect(
          "SELECT pin_hash FROM users WHERE role = 'admin' AND active = 1 AND must_change_pin = 0",
        )
        .get();
    final hashes = admins.map((row) => row.read<String>('pin_hash')).toList();
    return compute(_matchesAdmin, (pin, hashes));
  }
}

bool _matchesAdmin((String, List<String>) input) =>
    input.$2.any((hash) => PinHash.matches(input.$1, hash));

class CheckoutException implements Exception {
  const CheckoutException(this.message);

  final String message;
}
