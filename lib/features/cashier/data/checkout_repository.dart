import 'dart:convert';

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
import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/generated/app_localizations_en.dart';

final checkoutRepositoryProvider = Provider<CheckoutRepository>((ref) {
  return CheckoutRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    () {
      ref.invalidate(inventoryProductsProvider, asReload: true);
      invalidateInventoryValue(ref.container);
      ref.invalidate(salesReportProvider);
      ref.invalidate(rangeSalesProvider);
      ref.invalidate(cashierSalesProvider);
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
    String? requestId,
    String? customer,
    String? vehicle,
    String languageCode = 'en',
    AppLocalizations? uiText,
  }) async {
    final text = uiText ?? AppLocalizationsEn();
    final session = _session();
    if (session == null || session.mustChangePin) {
      throw CheckoutException(text.checkoutSignIn);
    }
    final lines = List<CartLine>.of(cart);
    if (lines.isEmpty || discount < 0 || cash < 0) {
      throw CheckoutException(text.checkoutInvalidPayment);
    }
    final payload = jsonEncode([
      session.user.id,
      discount,
      cash,
      customer,
      vehicle,
      [
        for (final line in lines)
          [
            line.id,
            line.barcode,
            line.price,
            line.quantity,
            // Preserve the stored payload format for cart-only payment retries.
            null,
            null,
            null,
          ],
      ],
    ]);
    Future<Receipt?> priorSale() async {
      if (requestId == null) return null;
      final row = await _db
          .customSelect(
            'SELECT request_payload, receipt_snapshot FROM sales WHERE request_id = ?',
            variables: [Variable(requestId)],
          )
          .getSingleOrNull();
      _checkSession(session, text);
      if (row == null) return null;
      if (row.read<String>('request_payload') != payload) {
        throw CheckoutException(text.checkoutRequestChanged);
      }
      return Receipt.decode(row.read<String>('receipt_snapshot'));
    }

    final existing = await priorSale();
    if (existing != null) return existing;
    final approvalRequired = discount > 0 && !session.isAdmin;
    if (approvalRequired && !PinHash.isValid(adminPin ?? '')) {
      throw CheckoutException(text.checkoutEnterAdminPin);
    }

    int? cartApprover;
    if (approvalRequired) {
      final approval = await _db.transaction(
        () => verifyAdminPin(_db, adminPin!, text: text),
      );
      cartApprover = approval.approverId;
      if (!approval.accepted) {
        throw CheckoutException(approval.message ?? text.pinIncorrectAdmin);
      }
    }

    final receipt = await _db.transaction(() async {
      _checkSession(session, text);
      final previous = await priorSale();
      if (previous != null) return previous;
      final ids = <int>{};
      final validated = <({int id, ReceiptLine item, int? unitCost})>[];
      var subtotal = 0;
      for (final line in lines) {
        if (line.quantity < 1 || !ids.add(line.id)) {
          throw CheckoutException(text.checkoutInvalidQuantity);
        }
        final product = await _db
            .customSelect(
              'SELECT name, price, cost, stock FROM products WHERE id = ? AND barcode = ? AND archived = 0',
              variables: [Variable(line.id), Variable(line.barcode)],
            )
            .getSingleOrNull();
        if (product == null) {
          throw CheckoutException(text.checkoutItemUnavailable);
        }
        final name = product.read<String>('name');
        final stock = product.read<int>('stock');
        final price = product.read<int>('price');
        final cost = product.read<int>('cost');
        if (stock < line.quantity || price != line.price) {
          throw CheckoutException(text.checkoutStockOrPriceChanged(name));
        }
        if (price > (0x7fffffffffffffff - subtotal) ~/ line.quantity) {
          throw CheckoutException(text.checkoutTotalTooLarge);
        }
        subtotal += price * line.quantity;
        validated.add((
          id: line.id,
          item: (name: name, price: price, quantity: line.quantity),
          unitCost: cost > 0 ? cost : null,
        ));
      }

      if (discount > subtotal) {
        throw CheckoutException(text.registerDiscountExceeds);
      }
      final total = subtotal - discount;
      if (cash < total) {
        throw CheckoutException(text.checkoutInsufficientCash);
      }

      final settings = await _db
          .customSelect(
            'SELECT shop_name, address, receipt_footer, phone, tin, return_policy, '
            'paper_width, receipt_copies, show_cashier, show_customer, '
            'show_barcode, show_disclaimer, language_code FROM settings WHERE id = 1',
          )
          .getSingle();
      final createdAt = DateTime.now();
      final id = await _db.customInsert(
        'INSERT INTO sales (user_id, created_at, total, discount, cash_received, change, request_id, request_payload) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable(session.user.id),
          Variable(createdAt.toUtc().toString().substring(0, 19)),
          Variable(total),
          Variable(discount),
          Variable(cash),
          Variable(cash - total),
          Variable<String>(requestId),
          Variable<String>(requestId == null ? null : payload),
        ],
      );
      final stocks = StockRepository(_db, _session);
      var cumulative = 0;
      var allocatedPaid = 0;
      for (final line in validated) {
        final item = line.item;
        final lineTotal = item.price * item.quantity;
        cumulative += lineTotal;
        // Difference consecutive cumulative shares so the final line absorbs any rounding remainder.
        final paidToHere = subtotal == 0
            ? 0
            : (BigInt.from(cumulative) *
                      BigInt.from(total) ~/
                      BigInt.from(subtotal))
                  .toInt();
        final cartShare = lineTotal - (paidToHere - allocatedPaid);
        allocatedPaid = paidToHere;
        await _db.customStatement(
          'INSERT INTO sale_items (sale_id, product_id, product_name, quantity, unit_price, unit_cost, is_cost_estimated, line_net, cart_discount_share) '
          'VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?)',
          [
            id,
            line.id,
            item.name,
            item.quantity,
            item.price,
            line.unitCost,
            lineTotal,
            cartShare,
          ],
        );
        await stocks.deductSaleItem(id, line.id);
      }
      _checkSession(session, text);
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
        languageCode: languageCode == 'fil' ? 'fil' : 'en',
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
          details:
              '$discount centavos, approver: ${cartApprover ?? session.user.id}',
        );
      }
      return receipt;
    });
    _onSale();
    return receipt;
  }

  void _checkSession(Session session, AppLocalizations text) {
    if (!identical(session, _session())) {
      throw CheckoutException(text.sessionChanged);
    }
  }
}

class CheckoutException implements Exception {
  const CheckoutException(this.message);

  final String message;
}
