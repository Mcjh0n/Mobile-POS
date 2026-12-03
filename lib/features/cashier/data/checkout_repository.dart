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
import '../domain/item_discount.dart';
import '../domain/receipt.dart';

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

final class ApprovedItemDiscount {
  const ApprovedItemDiscount._(
    this.discount,
    this.productId,
    this.session,
    this.approver,
    this.requestId,
  );
  final ItemDiscount discount;
  final int productId;
  final Session session;
  final int? approver;
  final String requestId;
}

class CheckoutRepository {
  CheckoutRepository(this._db, this._session, this._onSale);

  final AppDatabase _db;
  final Session? Function() _session;
  final void Function() _onSale;

  Future<int> _limit() async =>
      (await _db
              .customSelect(
                'SELECT item_discount_limit FROM settings WHERE id = 1',
              )
              .getSingle())
          .read<int>('item_discount_limit');

  Future<ApprovedItemDiscount> approveItemDiscount(
    CartLine line,
    ItemDiscount discount,
    String requestId, {
    String? adminPin,
  }) async {
    final session = _session();
    if (session == null || session.mustChangePin) {
      throw const CheckoutException('Please sign in.');
    }
    final gross = line.price * line.quantity;
    if (!discount.valid(gross)) {
      throw const CheckoutException('Discount too large');
    }
    int? approver;
    if (session.isAdmin) {
      approver = session.user.id;
    } else if (!discount.withinLimit(gross, await _limit())) {
      if (adminPin == null) throw const DiscountPinRequired();
      final result = await _db.transaction(() => verifyAdminPin(_db, adminPin));
      if (!result.accepted) throw CheckoutException(result.message!);
      approver = result.approverId;
    }
    _checkSession(session);
    return ApprovedItemDiscount._(
      discount,
      line.id,
      session,
      approver,
      requestId,
    );
  }

  Future<Receipt> checkout(
    List<CartLine> cart, {
    required int discount,
    required int cash,
    String? adminPin,
    String? requestId,
    Map<int, ApprovedItemDiscount> itemDiscounts = const {},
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
    final discounts = Map.of(itemDiscounts);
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
            discounts[line.id]?.discount.percent,
            discounts[line.id]?.discount.value,
            discounts[line.id]?.discount.reason,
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
      _checkSession(session);
      if (row == null) return null;
      if (row.read<String>('request_payload') != payload) {
        throw const CheckoutException('Payment request has changed.');
      }
      return Receipt.decode(row.read<String>('receipt_snapshot'));
    }

    final existing = await priorSale();
    if (existing != null) return existing;
    final approvalRequired = discount > 0 && !session.isAdmin;
    if (approvalRequired && !PinHash.isValid(adminPin ?? '')) {
      throw const CheckoutException('Enter a 4-digit admin PIN.');
    }

    int? cartApprover;
    if (approvalRequired) {
      final approval = await _db.transaction(
        () => verifyAdminPin(_db, adminPin!),
      );
      cartApprover = approval.approverId;
      if (!approval.accepted) {
        throw CheckoutException(approval.message ?? 'Incorrect admin PIN.');
      }
    }

    final receipt = await _db.transaction(() async {
      _checkSession(session);
      final previous = await priorSale();
      if (previous != null) return previous;
      final threshold = discounts.isEmpty ? 0 : await _limit();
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
        final gross = price * line.quantity;
        final applied = discounts[line.id];
        var reduction = 0;
        if (applied != null) {
          if (!applied.discount.valid(gross)) {
            throw const CheckoutException('Discount too large');
          }
          if (!identical(applied.session, session) ||
              applied.productId != line.id ||
              applied.requestId != requestId ||
              (!session.isAdmin &&
                  applied.approver == null &&
                  !applied.discount.withinLimit(gross, threshold))) {
            throw const CheckoutException(
              'Apply the item discount again for approval.',
            );
          }
          reduction = applied.discount.amount(gross);
        }
        subtotal += gross - reduction;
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
      final receiptDiscounts = <int, ReceiptDiscount>{};
      var cumulative = 0;
      var allocatedPaid = 0;
      for (final (index, line) in validated.indexed) {
        final item = line.item;
        final applied = discounts[line.id];
        final d = applied?.discount;
        final gross = item.price * item.quantity;
        final reduction = d?.amount(gross) ?? 0;
        final net = gross - reduction;
        cumulative += net;
        // Difference consecutive cumulative shares so the final line absorbs any rounding remainder.
        final paidToHere = subtotal == 0
            ? 0
            : (BigInt.from(cumulative) *
                      BigInt.from(total) ~/
                      BigInt.from(subtotal))
                  .toInt();
        final cartShare = net - (paidToHere - allocatedPaid);
        allocatedPaid = paidToHere;
        if (applied != null) {
          receiptDiscounts[index] = (
            description: applied.discount.description,
            amount: reduction,
          );
          await writeSessionAudit(
            _db,
            session,
            action: 'item_discount_applied',
            target: 'Receipt #$id / product #${line.id}',
            details:
                '${item.name}, $reduction centavos, reason: ${d!.reason ?? "none"}, approver: ${applied.approver ?? "cashier policy"}',
          );
        }
        await _db.customStatement(
          'INSERT INTO sale_items (sale_id, product_id, product_name, quantity, unit_price, unit_cost, is_cost_estimated, discount_centavos, discount_type, discount_percent, discount_reason, line_net, cart_discount_share) '
          'VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?, ?, ?, ?)',
          [
            id,
            line.id,
            item.name,
            item.quantity,
            item.price,
            line.unitCost,
            reduction,
            d == null
                ? "none"
                : d.percent
                ? "percent"
                : "fixed",
            d?.percent == true ? d!.value / 100 : null,
            d?.reason,
            net,
            cartShare,
          ],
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
        itemDiscounts: Map.unmodifiable(receiptDiscounts),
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

  void _checkSession(Session session) {
    if (!identical(session, _session())) {
      throw const CheckoutException('Your session changed.');
    }
  }
}

class DiscountPinRequired extends CheckoutException {
  const DiscountPinRequired() : super('Admin PIN required.');
}

class CheckoutException implements Exception {
  const CheckoutException(this.message);

  final String message;
}
