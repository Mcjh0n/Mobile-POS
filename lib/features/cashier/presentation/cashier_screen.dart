import 'dart:async';

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/auth/admin_pin.dart';
import '../../../core/auth/lockout.dart';
import '../../../core/auth/auto_lock_activity.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/pin_dots.dart';
import '../../../core/widgets/pin_keypad.dart';
import '../../../core/widgets/app_fields.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/product.dart';
import '../../settings/data/settings_repository.dart';
import '../../../core/config/app_language.dart';
import '../../../core/config/store_template.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/checkout_repository.dart';
import '../domain/receipt.dart';
import 'cart_activity.dart';
import 'receipt_screen.dart';
import 'register_scan_feedback.dart';

part 'register_cart_line.dart';
part 'register_search.dart';
part 'register_sheets.dart';
part 'register_payment.dart';
part 'register_scanner.dart';
part 'register_cart.dart';
part 'register_feedback.dart';
part 'register_product_input.dart';

class CashierScreen extends ConsumerStatefulWidget {
  const CashierScreen({super.key});

  @override
  ConsumerState<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends ConsumerState<CashierScreen>
    with _RegisterFeedback, _RegisterProductInput {
  @override
  final _cart = <int, _RegisterLine>{};
  static String _newRequestId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _requestId = _newRequestId();

  final _cartOrder = <int>[]; // newest first
  String _discount = '';
  bool _percentageDiscount = false;
  bool _paying = false;
  Receipt? _receipt;

  int? _appliedDiscountCents;
  String _appliedDiscountLabel = '';
  String? _approvedAdminPin;

  @override
  final _cartScrollController = ScrollController();

  @override
  void dispose() {
    _cartScrollController.dispose();
    super.dispose();
  }

  void _updateCartActivity() {
    ref
        .read(cartActivityProvider.notifier)
        .update(hasItems: _cart.isNotEmpty, paying: _paying);
  }

  @override
  ({String message, bool added}) _add(Product product) {
    final l10n = appText(context);
    final id = product.id!;
    final line = _cart[id];
    final quantity = (line?.quantity ?? 0) + 1;
    if (quantity > product.stock) {
      return (message: l10n.registerStockLimit(product.name), added: false);
    }
    if (line != null &&
        (line.product.price != product.price ||
            line.product.barcode != product.barcode)) {
      return (
        message: l10n.registerRemoveBeforeAdd(line.product.name),
        added: false,
      );
    }
    setState(() {
      _cart[id] = (product: product, quantity: quantity);
      // Newest on top
      _cartOrder.remove(id);
      _cartOrder.insert(0, id);
    });
    _updateCartActivity();
    return (message: l10n.registerAddedItem(product.name), added: true);
  }

  void _setQuantity(int id, int qty) {
    final line = _cart[id];
    if (line == null || qty < 1) return;
    setState(() => _cart[id] = (product: line.product, quantity: qty));
  }

  void _remove(int id) {
    final l10n = appText(context);
    final removed = _cart.remove(id);
    _cartOrder.remove(id);
    setState(() {});
    _updateCartActivity();
    if (removed != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.registerRemovedItem(removed.product.name)),
            action: SnackBarAction(
              label: l10n.registerUndo,
              onPressed: () {
                setState(() {
                  _cart[id] = removed;
                  _cartOrder.insert(0, id);
                });
                _updateCartActivity();
              },
            ),
          ),
        );
    }
  }

  void _clearCart() {
    final l10n = appText(context);
    final count = _cart.values.fold(0, (sum, line) => sum + line.quantity);
    showPosDialog<String>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: l10n.registerClearCartQuestion,
        message: l10n.registerClearCartMessage(count),
        confirmLabel: l10n.registerConfirmClear,
        destructive: true,
      ),
    ).then((confirmed) {
      if (confirmed != null && mounted) {
        setState(() {
          _cart.clear();
          _requestId = _newRequestId();
          _cartOrder.clear();
          _appliedDiscountCents = null;
          _appliedDiscountLabel = '';
          _approvedAdminPin = null;
          _percentageDiscount = false;
          _discount = '';
        });
        _updateCartActivity();
      }
    });
  }

  Future<void> _showDiscountSheet() async {
    final result = await _requestCartDiscount(
      context,
      needsPin: ref.read(sessionProvider)?.isAdmin != true,
      subtotal: _calcTotals().subtotal,
      previous: _appliedDiscountCents == null
          ? null
          : (
              cents: _appliedDiscountCents!,
              isPercent: _percentageDiscount,
              label: _appliedDiscountLabel,
            ),
    );
    if (result == null || !mounted) return;
    final choice = result.choice;
    if (choice.cents == 0) {
      _removeDiscount();
      return;
    }
    setState(() {
      _appliedDiscountCents = choice.cents;
      _appliedDiscountLabel = choice.label;
      _approvedAdminPin = result.pin;
      _percentageDiscount = choice.isPercent;
      _discount = pesoInput(choice.cents);
    });
  }

  void _removeDiscount() {
    setState(() {
      _appliedDiscountCents = null;
      _appliedDiscountLabel = '';
      _approvedAdminPin = null;
      _percentageDiscount = false;
      _discount = '';
    });
  }

  Future<void> _showPaySheet(int total, int discount) async {
    final template = await ref
        .read(storeTemplateProvider.future)
        .catchError((_) => StoreTemplate.autoMotorParts);
    if (!mounted) return;
    final payment = await _requestCashPayment(
      context,
      total: total,
      showCustomerNote: template.showCustomerNote,
    );
    if (payment != null && mounted) {
      final language = await ref
          .read(receiptLanguageProvider.future)
          .catchError((_) => AppLanguage.system);
      if (!mounted) return;
      await _doCheckout(
        discount,
        payment.cash,
        languageCode:
            language.locale?.languageCode ?? appText(context).localeName,
        customer: payment.customer,
        vehicle: payment.vehicle,
      );
    }
  }

  Future<void> _doCheckout(
    int discount,
    int cash, {
    String? customer,
    String? vehicle,
    required String languageCode,
  }) async {
    if (_paying) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _paying = true);
    _updateCartActivity();
    final autoLockActivity = ref.read(autoLockActivityProvider);
    final activityToken = autoLockActivity.begin();
    try {
      final session = ref.read(sessionProvider);
      final needsPin = discount > 0 && session?.isAdmin != true;
      final pin = needsPin
          ? (_approvedAdminPin ??
                await _requestDiscountPin(
                  context,
                  reason: 'Discount ${pesos(discount)}',
                ))
          : null;
      if (!mounted || (needsPin && pin == null)) return;
      final receipt = await _saveRegisterPayment(
        ref.read(checkoutRepositoryProvider),
        _cart.values,
        requestId: _requestId,
        discount: discount,
        cash: cash,
        pin: pin,
        customer: customer,
        vehicle: vehicle,
        languageCode: languageCode,
        uiText: appText(context),
      );
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _requestId = _newRequestId();
        _cartOrder.clear();
        _discount = '';
        _percentageDiscount = false;
        _appliedDiscountCents = null;
        _appliedDiscountLabel = '';
        _approvedAdminPin = null;
        _receipt = receipt;
      });
    } on CheckoutException catch (error) {
      if (mounted) {
        _approvedAdminPin = null;
        ref.invalidate(inventoryProductsProvider);
        _showToast(error.message);
      }
    } catch (_) {
      if (mounted) _showToast(appText(context).registerSaleFailed);
    } finally {
      autoLockActivity.end(activityToken);
      if (mounted) {
        setState(() => _paying = false);
        _updateCartActivity();
      }
    }
  }

  ({int? subtotal, int? discount, int? total}) _calcTotals() {
    final subtotal = _cart.values.fold(
      BigInt.zero,
      (sum, line) =>
          sum + BigInt.from(line.product.price) * BigInt.from(line.quantity),
    );
    final cents = subtotal.isValidInt ? subtotal.toInt() : null;
    if (cents == null) return (subtotal: null, discount: null, total: null);

    final enteredDiscount = _amount(_discount);
    final validPercentage = enteredDiscount != null && enteredDiscount <= 10000;
    final discount = _percentageDiscount
        ? validPercentage
              ? ((subtotal * BigInt.from(enteredDiscount) +
                            BigInt.from(5000)) ~/
                        BigInt.from(10000))
                    .toInt()
              : null
        : enteredDiscount;

    if (discount == null || discount > cents) {
      return (subtotal: cents, discount: null, total: null);
    }

    return (subtotal: cents, discount: discount, total: cents - discount);
  }

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    if (receipt != null) {
      return ReceiptScreen(
        receipt: receipt,
        onDone: () => setState(() => _receipt = null),
      );
    }

    final totals = _calcTotals();

    return _RegisterCart(
      search: _CashierSearch(
        cart: Map.unmodifiable(_cart),
        paying: _paying,
        onAdd: _addFromSearch,
        onBarcodeSubmitted: _tryAutoAddByBarcode,
        onScan: _scan,
      ),
      order: _cartOrder,
      cart: _cart,
      controller: _cartScrollController,
      paying: _paying,
      totals: totals,
      discountLabel: _appliedDiscountCents == null
          ? null
          : _appliedDiscountLabel,
      onScan: _scan,
      onClear: _clearCart,
      onRemove: _remove,
      onSetQuantity: _setQuantity,
      onIncrease: (product) {
        final result = _add(product);
        if (!result.added) _showToast(result.message);
      },
      onEditQuantity: (id, line) =>
          _showQuantityEditor(id, line, line.product.stock),
      onDiscount: _showDiscountSheet,
      onRemoveDiscount: _removeDiscount,
      onPay: _showPaySheet,
    );
  }

  void _showQuantityEditor(
    int id,
    ({Product product, int quantity}) line,
    int maxStock,
  ) {
    AppSheet.show<int>(
      context,
      title: appText(context).registerEnterQuantity,
      aboveDockedNavigation: true,
      builder: (_) =>
          _QuantityEditor(initial: line.quantity, maximum: maxStock),
    ).then((qty) {
      if (qty != null && mounted) _setQuantity(id, qty);
    });
  }
}

int? _amount(String input) {
  final value = input.trim();
  if (value.isEmpty) return 0;
  if (!RegExp(r'^(?:[0-9]+(?:\.[0-9]{0,2})?|\.[0-9]{1,2})?$').hasMatch(value)) {
    return null;
  }
  final parts = value.split('.');
  final cents = parts.length == 1 ? '00' : parts.last.padRight(2, '0');
  return int.tryParse('${parts.first}$cents', radix: 10);
}
