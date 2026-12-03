import 'dart:async';
import 'dart:math';

import '../domain/item_discount.dart';
import 'item_discount_sheet.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/auth/auto_lock_activity.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/product.dart';
import '../data/checkout_repository.dart';
import '../domain/receipt.dart';
import 'cart_activity.dart';
import 'receipt_screen.dart';

// ---------------------------------------------------------------------------
// Cashier screen – redesigned UI/UX (Task 5E)
// Products list hidden by default; shown only when searching/scanning.
// Cart is the main content area.
// ---------------------------------------------------------------------------

class CashierScreen extends ConsumerStatefulWidget {
  const CashierScreen({super.key});

  @override
  ConsumerState<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends ConsumerState<CashierScreen> {
  // ── Cart state ──────────────────────────────────────────────────────────
  final _cart = <int, ({Product product, int quantity})>{};
  final _itemDiscounts = <int, ApprovedItemDiscount>{};
  static String _newRequestId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _requestId = _newRequestId();

  Future<void> _editItemDiscount(int id) async {
    final line = _cart[id]!;
    final result = await showPosSheet<ItemDiscount>(
      context: context,
      builder: (_) => ItemDiscountSheet(
        product: line.product,
        quantity: line.quantity,
        admin: ref.read(sessionProvider)?.isAdmin == true,
        current: _itemDiscounts[id]?.discount,
      ),
    );
    if (!mounted || result == null) return;
    if (result.value == 0) {
      setState(() => _itemDiscounts.remove(id));
      return;
    }
    final cartLine = (
      id: id,
      barcode: line.product.barcode,
      price: line.product.price,
      quantity: line.quantity,
    );
    final repo = ref.read(checkoutRepositoryProvider);
    try {
      late ApprovedItemDiscount applied;
      try {
        applied = await repo.approveItemDiscount(cartLine, result, _requestId);
      } on DiscountPinRequired {
        if (!mounted) return;
        final pin = await requestAdminPin(context, title: 'Approve discount');
        if (!mounted || pin == null) return;
        applied = await repo.approveItemDiscount(
          cartLine,
          result,
          _requestId,
          adminPin: pin,
        );
      }
      if (mounted) setState(() => _itemDiscounts[id] = applied);
    } on CheckoutException catch (error) {
      if (mounted) _showToast(error.message);
    }
  }

  final _cartOrder = <int>[]; // newest first
  String _discount = '';
  bool _percentageDiscount = false;
  bool _paying = false;
  Receipt? _receipt;

  // ── Discount state (collapsed by default) ──────────────────────────────
  int? _appliedDiscountCents;
  String _appliedDiscountLabel = '';
  String? _approvedAdminPin;

  OverlayEntry? _toastOverlay;
  Timer? _toastTimer;

  // ── Cart scroll ────────────────────────────────────────────────────────
  final _cartScrollController = ScrollController();

  @override
  void dispose() {
    _removeToastOverlay();
    _cartScrollController.dispose();
    super.dispose();
  }

  // ── Cart helpers (unchanged logic) ──────────────────────────────────────

  void _updateCartActivity() {
    ref
        .read(cartActivityProvider.notifier)
        .update(hasItems: _cart.isNotEmpty, paying: _paying);
  }

  ({String message, bool added}) _add(Product product) {
    final id = product.id!;
    final line = _cart[id];
    final quantity = (line?.quantity ?? 0) + 1;
    if (quantity > product.stock) {
      return (
        message: 'Stock limit reached for ${product.name}.',
        added: false,
      );
    }
    if (line != null &&
        (line.product.price != product.price ||
            line.product.barcode != product.barcode)) {
      return (
        message: 'Remove ${line.product.name} before adding it again.',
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
    return (message: 'Added: ${product.name}', added: true);
  }

  void _setQuantity(int id, int qty) {
    final line = _cart[id];
    if (line == null || qty < 1) return;
    setState(() => _cart[id] = (product: line.product, quantity: qty));
  }

  void _remove(int id) {
    final removed = _cart.remove(id);
    final discount = _itemDiscounts.remove(id);
    _cartOrder.remove(id);
    setState(() {});
    _updateCartActivity();
    if (removed != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Removed ${removed.product.name}'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                setState(() {
                  _cart[id] = removed;
                  if (discount != null) _itemDiscounts[id] = discount;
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
    showPosDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear cart?'),
        content: const Text(
          'All items will be removed. This cannot be undone.',
        ),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Clear'),
              ),
            ],
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        setState(() {
          _cart.clear();
          _itemDiscounts.clear();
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

  // ── Search helpers ─────────────────────────────────────────────────────

  Future<bool> _tryAutoAddByBarcode(String barcode) async {
    final product = await ref
        .read(inventoryRepositoryProvider)
        .findCashierBarcode(barcode);
    if (!mounted || product == null) return false;
    final result = _add(product);
    HapticFeedback.lightImpact();
    if (result.added) {
      _showAddedToast(result.message);
    } else {
      _showToast(result.message);
    }
    return result.added;
  }

  bool _addFromSearch(Product product) {
    final result = _add(product);
    if (result.added) {
      HapticFeedback.lightImpact();
      _showAddedToast(result.message);
      // Scroll to top to show newest item
      if (_cartScrollController.hasClients) {
        _cartScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } else {
      _showToast(result.message);
    }
    return result.added;
  }

  void _showAddedToast(String message) {
    _removeToastOverlay();
    final overlay = Overlay.of(context, rootOverlay: false);
    _toastOverlay = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + PosStyle.inset,
        left: PosStyle.inset,
        right: PosStyle.inset,
        child: IgnorePointer(
          child: Center(
            child: Material(
              elevation: 4,
              borderRadius: PosStyle.pill,
              color: PosStyle.navy,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PosStyle.inset,
                  vertical: PosStyle.small,
                ),
                child: Text(
                  message,
                  style: PosStyle.body.copyWith(color: PosStyle.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_toastOverlay!);
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) _removeToastOverlay();
    });
  }

  void _removeToastOverlay() {
    _toastTimer?.cancel();
    _toastTimer = null;
    _toastOverlay?.remove();
    _toastOverlay?.dispose();
    _toastOverlay = null;
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ── Scanner ────────────────────────────────────────────────────────────

  void _scan() {
    FocusManager.instance.primaryFocus?.unfocus();
    final shopName =
        ref.read(shopNameProvider).asData?.value ?? defaultShopName;
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => AutoLockPause(
          child: _CashierScanner(
            shopName: shopName,
            onBarcode: (barcode) async {
              final product = await ref
                  .read(inventoryRepositoryProvider)
                  .findCashierBarcode(barcode);
              if (!mounted) {
                return (message: 'Scanner closed.', added: false);
              }
              if (product != null) return _add(product);
              final isAdmin = ref.read(sessionProvider)?.isAdmin == true;
              return (
                message: isAdmin
                    ? 'Barcode $barcode not found'
                    : 'Barcode $barcode not found',
                added: false,
              );
            },
            isAdmin: ref.read(sessionProvider)?.isAdmin == true,
            onAddProduct: () => context.push('/inventory/add'),
          ),
        ),
      ),
    );
  }

  // ── Discount bottom sheet ──────────────────────────────────────────────

  void _showDiscountSheet() {
    final session = ref.read(sessionProvider);
    final needsPin = session?.isAdmin != true;

    showPosSheet<({int cents, bool isPercent, String label})?>(
      context: context,
      builder: (context) => _DiscountSheet(needsPin: needsPin),
    ).then((result) {
      if (result != null && mounted) {
        if (needsPin) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            requestAdminPin(context, title: 'Approve discount').then((pin) {
              if (pin != null && mounted) {
                setState(() {
                  _appliedDiscountCents = result.cents;
                  _appliedDiscountLabel = result.label;
                  _approvedAdminPin = pin;
                  _percentageDiscount = result.isPercent;
                  _discount = pesoInput(result.cents);
                });
              }
            });
          });
        } else {
          setState(() {
            _appliedDiscountCents = result.cents;
            _appliedDiscountLabel = result.label;
            _approvedAdminPin = null;
            _percentageDiscount = result.isPercent;
            _discount = pesoInput(result.cents);
          });
        }
      }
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

  // ── Pay sheet ──────────────────────────────────────────────────────────

  void _showPaySheet(int total, int discount) {
    FocusManager.instance.primaryFocus?.unfocus();
    showPosSheet<({int cash, String? customer, String? vehicle})?>(
      context: context,
      builder: (context) => AutoLockPause(child: _PaySheet(total: total)),
    ).then((payment) {
      if (payment != null && mounted) {
        _doCheckout(
          discount,
          payment.cash,
          customer: payment.customer,
          vehicle: payment.vehicle,
        );
      }
    });
  }

  Future<void> _doCheckout(
    int discount,
    int cash, {
    String? customer,
    String? vehicle,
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
                await requestAdminPin(context, title: 'Approve discount'))
          : null;
      if (!mounted || (needsPin && pin == null)) return;
      final receipt = await ref
          .read(checkoutRepositoryProvider)
          .checkout(
            [
              for (final line in _cart.values)
                (
                  id: line.product.id!,
                  barcode: line.product.barcode,
                  price: line.product.price,
                  quantity: line.quantity,
                ),
            ],
            discount: discount,
            cash: cash,
            adminPin: pin,
            requestId: _requestId,
            itemDiscounts: _itemDiscounts,
            customer: customer,
            vehicle: vehicle,
          );
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _itemDiscounts.clear();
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
      if (mounted) _showToast('Could not save the sale. Please try again.');
    } finally {
      autoLockActivity.end(activityToken);
      if (mounted) {
        setState(() => _paying = false);
        _updateCartActivity();
      }
    }
  }

  // ── Totals calculation ─────────────────────────────────────────────────

  ({int? subtotal, int? discount, int? total}) _calcTotals() {
    final subtotal = _cart.values.fold(BigInt.zero, (sum, line) {
      final gross =
          BigInt.from(line.product.price) * BigInt.from(line.quantity);
      final d = _itemDiscounts[line.product.id]?.discount;
      return sum +
          gross -
          BigInt.from(gross.isValidInt ? d?.amount(gross.toInt()) ?? 0 : 0);
    });
    final cents = subtotal.isValidInt ? subtotal.toInt() : null;
    if (_cart.values.any(
      (l) =>
          _itemDiscounts[l.product.id]?.discount.valid(
            l.product.price * l.quantity,
          ) ==
          false,
    )) {
      return (subtotal: null, discount: null, total: null);
    }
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

  // ── Build ──────────────────────────────────────────────────────────────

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

    return Column(
      children: [
        _CashierSearch(
          cart: Map.unmodifiable(_cart),
          paying: _paying,
          onAdd: _addFromSearch,
          onBarcodeSubmitted: _tryAutoAddByBarcode,
          onScan: _scan,
        ),

        // ── Cart (main content) ────────────────────────────────────────
        Expanded(child: _cart.isEmpty ? _buildEmptyCart() : _buildCartList()),

        // ── Discount chip ──────────────────────────────────────────────
        if (_cart.isNotEmpty) _buildDiscountArea(),

        // ── Bottom summary card ────────────────────────────────────────
        _buildSummaryCard(totals),
      ],
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: PosStyle.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_cart_outlined, size: 64, color: PosStyle.hint),
            const SizedBox(height: PosStyle.gap),
            Text(
              'Cart is empty',
              style: PosStyle.section.copyWith(color: PosStyle.hint),
            ),
            const SizedBox(height: PosStyle.small),
            Text(
              'Scan or search a product to start a sale.',
              style: PosStyle.subtitle,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartList() {
    final theme = Theme.of(context);
    return ListView.builder(
      controller: _cartScrollController,
      padding: EdgeInsets.fromLTRB(
        PosStyle.inset,
        PosStyle.small,
        PosStyle.inset,
        PosStyle.small,
      ),
      itemCount: _cartOrder.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  'Cart (${_cart.length})',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: _paying ? null : _clearCart,
                child: const Text('Clear'),
              ),
            ],
          );
        }
        final id = _cartOrder[index - 1];
        final line = _cart[id];
        if (line == null) return const SizedBox.shrink();
        return Padding(
          key: ValueKey(id),
          padding: const EdgeInsets.only(bottom: PosStyle.small),
          child: Dismissible(
            key: ValueKey('cart-$id'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: PosStyle.inset),
              decoration: BoxDecoration(
                color: PosStyle.errorTint,
                borderRadius: PosStyle.cardRadius,
              ),
              child: Icon(Icons.delete_outline, color: PosStyle.error),
            ),
            onDismissed: (_) => _remove(id),
            child: _CartItemCard(
              product: line.product,
              quantity: line.quantity,
              maxStock: line.product.stock,
              discount: _itemDiscounts[id]?.discount,
              admin: ref.read(sessionProvider)?.isAdmin == true,
              editDiscount: () => _editItemDiscount(id),
              removeDiscount: () => setState(() => _itemDiscounts.remove(id)),
              paying: _paying,
              onDecrease: line.quantity > 1
                  ? () => _setQuantity(id, line.quantity - 1)
                  : null,
              onIncrease: line.quantity < line.product.stock
                  ? () {
                      final result = _add(line.product);
                      if (!result.added) _showToast(result.message);
                    }
                  : null,
              onQuantityTap: () =>
                  _showQuantityEditor(id, line, line.product.stock),
              onRemove: () => _remove(id),
            ),
          ),
        );
      },
    );
  }

  void _showQuantityEditor(
    int id,
    ({Product product, int quantity}) line,
    int maxStock,
  ) {
    final controller = TextEditingController(text: '${line.quantity}');
    showPosDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter quantity'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(hintText: '1–$maxStock'),
        ),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final qty = int.tryParse(controller.text);
                  Navigator.pop(context, qty);
                },
                child: const Text('Set'),
              ),
            ],
          ),
        ],
      ),
    ).then((qty) {
      controller.dispose();
      if (qty != null && mounted) {
        if (qty < 1) {
          _showToast('Quantity must be at least 1.');
        } else if (qty > maxStock) {
          _showToast('Only $maxStock in stock');
        } else {
          _setQuantity(id, qty);
        }
      }
    });
  }

  Widget _buildDiscountArea() {
    if (_appliedDiscountCents != null && _appliedDiscountCents! > 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PosStyle.inset,
          vertical: PosStyle.small,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: InputChip(
            label: Text('Discount $_appliedDiscountLabel'),
            deleteIcon: const Icon(Icons.close, size: PosStyle.smallIcon),
            onDeleted: _paying ? null : _removeDiscount,
            backgroundColor: PosStyle.blueTint,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: PosStyle.inset,
        vertical: PosStyle.small,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          height: 48,
          child: ActionChip(
            avatar: const Icon(
              Icons.percent,
              size: PosStyle.smallIcon,
              color: Color(0xFF1D4ED8),
            ),
            label: const Text(
              'Add discount',
              style: TextStyle(color: Color(0xFF1D4ED8)),
            ),
            backgroundColor: const Color(0xFFDBEAFE),
            side: BorderSide.none,
            onPressed: _paying ? null : _showDiscountSheet,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    ({int? subtotal, int? discount, int? total}) totals,
  ) {
    final hasItems = _cart.isNotEmpty;
    final total = totals.total;
    final canPay = !_paying && hasItems && total != null && total >= 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PosStyle.inset,
        0,
        PosStyle.inset,
        PosStyle.small,
      ),
      child: PosSurface(
        padding: const EdgeInsets.all(PosStyle.gap),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (totals.subtotal != null)
              Row(
                children: [
                  const Expanded(
                    child: Text('Subtotal', style: PosStyle.subtitle),
                  ),
                  Text(pesos(totals.subtotal!), style: PosStyle.money),
                ],
              ),
            if (totals.discount != null && totals.discount! > 0) ...[
              const SizedBox(height: PosStyle.ring),
              Row(
                children: [
                  const Expanded(
                    child: Text('Discount', style: PosStyle.subtitle),
                  ),
                  Text(
                    '-${pesos(totals.discount!)}',
                    style: PosStyle.money.copyWith(color: PosStyle.error),
                  ),
                ],
              ),
            ],
            if (total != null) ...[
              const SizedBox(height: PosStyle.ring),
              Row(
                children: [
                  const Expanded(
                    child: Text('Total', style: PosStyle.cardTitle),
                  ),
                  Text(pesos(total), style: PosStyle.grandTotal),
                ],
              ),
            ],
            const SizedBox(height: PosStyle.gap),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: canPay
                    ? () => _showPaySheet(total, totals.discount ?? 0)
                    : null,
                style: FilledButton.styleFrom(shape: const StadiumBorder()),
                child: Text(
                  total != null ? 'Pay ${pesos(total)}' : 'Pay',
                  style: PosStyle.button.copyWith(
                    color: canPay ? PosStyle.white : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// Cart item card
// =========================================================================

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.product,
    required this.quantity,
    required this.maxStock,
    required this.discount,
    required this.admin,
    required this.editDiscount,
    required this.removeDiscount,
    required this.paying,
    this.onDecrease,
    this.onIncrease,
    required this.onQuantityTap,
    required this.onRemove,
  });

  final Product product;
  final int quantity;
  final int maxStock;
  final ItemDiscount? discount;
  final bool admin;
  final VoidCallback editDiscount, removeDiscount;
  final bool paying;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onQuantityTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final lineTotal = product.price * quantity;
    final atMax = quantity >= maxStock;

    return PosSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: PosStyle.inset,
        vertical: PosStyle.gap,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: PosStyle.cardTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pesos(product.price)} each',
                      style: PosStyle.subtitle,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PosStyle.small),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (discount != null)
                    Text(
                      pesos(lineTotal),
                      style: PosStyle.subtitle.copyWith(
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    pesos(
                      (lineTotal - (discount?.amount(lineTotal) ?? 0)).clamp(
                        0,
                        lineTotal < 0 ? 0 : lineTotal,
                      ),
                    ),
                    style: PosStyle.money,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remove item',
                    onPressed: paying ? null : onRemove,
                    iconSize: 20,
                    constraints: const BoxConstraints.tightFor(
                      width: PosStyle.target,
                      height: 48,
                    ),
                  ),
                ],
              ),
            ],
          ),
          InputChip(
            materialTapTargetSize: MaterialTapTargetSize.padded,
            label: Text(
              discount == null ? '% Discount' : '-${discount!.label}',
            ),
            onPressed: paying ? null : editDiscount,
            onDeleted: paying || discount == null ? null : removeDiscount,
          ),
          if (discount != null && !discount!.valid(lineTotal))
            Text('Discount too large', style: PosStyle.errorText)
          else if (discount != null &&
              admin &&
              lineTotal - discount!.amount(lineTotal) <
                  (product.cost ?? 0) * quantity)
            const Text('Net unit price is below cost.', style: PosStyle.body),
          const SizedBox(height: PosStyle.small),
          Row(
            children: [
              // Stepper
              SizedBox(
                width: PosStyle.target,
                height: PosStyle.target,
                child: IconButton.filledTonal(
                  tooltip: 'Decrease quantity',
                  onPressed: paying ? null : onDecrease,
                  icon: const Icon(Icons.remove),
                ),
              ),
              const SizedBox(width: PosStyle.small),
              InkWell(
                borderRadius: PosStyle.cardRadius,
                onTap: paying ? null : onQuantityTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: PosStyle.target,
                    minHeight: PosStyle.target,
                  ),
                  child: Center(
                    child: Text('$quantity', style: PosStyle.money),
                  ),
                ),
              ),
              const SizedBox(width: PosStyle.small),
              SizedBox(
                width: PosStyle.target,
                height: PosStyle.target,
                child: IconButton.filledTonal(
                  tooltip: 'Increase quantity',
                  onPressed: paying ? null : onIncrease,
                  icon: const Icon(Icons.add),
                ),
              ),
              if (atMax) ...[
                const SizedBox(width: PosStyle.small),
                Expanded(
                  child: Text(
                    'Only $maxStock in stock',
                    style: PosStyle.errorText.copyWith(fontSize: 14),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// =========================================================================
// Search results floating card
// =========================================================================

class _CashierSearch extends ConsumerStatefulWidget {
  const _CashierSearch({
    required this.cart,
    required this.paying,
    required this.onAdd,
    required this.onBarcodeSubmitted,
    required this.onScan,
  });

  final Map<int, ({Product product, int quantity})> cart;
  final bool paying;
  final bool Function(Product) onAdd;
  final Future<bool> Function(String) onBarcodeSubmitted;
  final VoidCallback onScan;

  @override
  ConsumerState<_CashierSearch> createState() => _CashierSearchState();
}

class _CashierSearchState extends ConsumerState<_CashierSearch> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _link = LayerLink();
  OverlayEntry? _results;
  Timer? _debounce;
  String _query = '';

  @override
  void didUpdateWidget(covariant _CashierSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cart != widget.cart || oldWidget.paying != widget.paying) {
      _results?.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeResults();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() => _query = '');
      _removeResults();
      return;
    }
    _showResults();
    setState(() => _query = '');
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() => _query = query);
      _results?.markNeedsBuild();
    });
  }

  void _showResults() {
    if (_results != null) return;
    _results = OverlayEntry(builder: _buildResultsOverlay);
    Overlay.of(context, rootOverlay: false).insert(_results!);
  }

  void _removeResults() {
    _results?.remove();
    _results?.dispose();
    _results = null;
  }

  void _clear({bool keepFocus = true}) {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _query = '');
    _removeResults();
    if (keepFocus) _focus.requestFocus();
  }

  Widget _buildResultsOverlay(BuildContext context) => Positioned(
    width: MediaQuery.sizeOf(context).width - 2 * PosStyle.inset,
    child: CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      offset: const Offset(0, 4),
      targetAnchor: Alignment.bottomLeft,
      followerAnchor: Alignment.topLeft,
      child: TapRegion(
        onTapOutside: (_) => _clear(keepFocus: false),
        child: RepaintBoundary(
          child: _SearchResultsCard(
            query: _query,
            cart: widget.cart,
            paying: widget.paying,
            onAdd: (product) {
              if (widget.onAdd(product)) _clear();
            },
            isAdmin: ref.read(sessionProvider)?.isAdmin == true,
          ),
        ),
      ),
    ),
  );

  Future<void> _submitBarcode(String value) async {
    if (await widget.onBarcodeSubmitted(value.trim())) _clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      PosStyle.inset,
      PosStyle.inset,
      PosStyle.inset,
      PosStyle.small,
    ),
    child: CompositedTransformTarget(
      link: _link,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              enabled: !widget.paying,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_outlined),
                hintText: 'Search name or barcode',
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clear,
                        tooltip: 'Clear search',
                      )
                    : null,
              ),
              onChanged: _changed,
              onSubmitted: _submitBarcode,
            ),
          ),
          const SizedBox(width: PosStyle.small),
          SizedBox(
            width: PosStyle.target,
            height: PosStyle.target,
            child: IconButton.filledTonal(
              tooltip: 'Scan barcode',
              onPressed: widget.paying ? null : widget.onScan,
              icon: const Icon(Icons.qr_code_scanner_outlined),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SearchResultsCard extends ConsumerWidget {
  const _SearchResultsCard({
    required this.query,
    required this.cart,
    required this.paying,
    required this.onAdd,
    required this.isAdmin,
  });

  final String query;
  final Map<int, ({Product product, int quantity})> cart;
  final bool paying;
  final ValueChanged<Product> onAdd;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(cashierSearchProvider(query));
    final products = search.asData?.value ?? const <Product>[];

    return Material(
      elevation: 2,
      borderRadius: PosStyle.cardRadius,
      color: PosStyle.white,
      child: search.isLoading && query.isNotEmpty
          ? const Padding(
              padding: PosStyle.page,
              child: Center(child: Text('Searching…')),
            )
          : products.isEmpty
          ? Padding(
              padding: PosStyle.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    search.hasError
                        ? 'Could not search products.'
                        : 'No product found',
                    style: PosStyle.subtitle,
                  ),
                  if (isAdmin)
                    TextButton.icon(
                      onPressed: () => context.push('/inventory/add'),
                      icon: const Icon(Icons.add),
                      label: const Text('Add product'),
                    ),
                ],
              ),
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 10 * 76.0),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  final remaining =
                      product.stock - (cart[product.id]?.quantity ?? 0);
                  final outOfStock = remaining <= 0;
                  final isLow = !outOfStock && product.isLow;

                  return Opacity(
                    opacity: outOfStock ? 0.5 : 1.0,
                    child: ListTile(
                      key: ValueKey('search-${product.id}'),
                      onTap: outOfStock || paying ? null : () => onAdd(product),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: PosStyle.inset,
                        vertical: PosStyle.small,
                      ),
                      title: Text(
                        product.name,
                        style: PosStyle.cardTitle.copyWith(fontSize: 17),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: product.barcode.isEmpty
                                  ? 'No barcode'
                                  : product.barcode,
                            ),
                            TextSpan(
                              text: ' · ${pesos(product.price)}',
                              style: PosStyle.inlineMoney,
                            ),
                          ],
                        ),
                        style: PosStyle.subtitle,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StockChip(
                            stock: remaining,
                            isLow: isLow,
                            outOfStock: outOfStock,
                          ),
                          if (!outOfStock && !paying)
                            IconButton(
                              constraints: const BoxConstraints.tightFor(
                                width: 48,
                                height: 48,
                              ),
                              tooltip: 'Add ${product.name}',
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => onAdd(product),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({
    required this.stock,
    required this.isLow,
    required this.outOfStock,
  });

  final int stock;
  final bool isLow;
  final bool outOfStock;

  @override
  Widget build(BuildContext context) {
    if (outOfStock) {
      return const PosChip('Out of stock', tone: PosTone.error);
    }
    if (isLow) {
      return PosChip(
        '$stock in stock · LOW',
        icon: Icons.warning_amber_outlined,
        tone: PosTone.low,
        uppercase: false,
      );
    }
    return PosChip('$stock in stock', tone: PosTone.success, uppercase: false);
  }
}

// =========================================================================
// Discount bottom sheet
// =========================================================================

class _DiscountSheet extends StatefulWidget {
  const _DiscountSheet({required this.needsPin});
  final bool needsPin;

  @override
  State<_DiscountSheet> createState() => _DiscountSheetState();
}

class _DiscountSheetState extends State<_DiscountSheet> {
  bool _isPercent = false;
  String _value = '';

  @override
  Widget build(BuildContext context) {
    final isValid = _amount(_value) != null && _amount(_value)! > 0;
    final validPercentage = _isPercent ? (_amount(_value) ?? 0) <= 10000 : true;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          PosStyle.inset,
          0,
          PosStyle.inset,
          MediaQuery.viewInsetsOf(context).bottom + PosStyle.inset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add Discount', style: PosStyle.section),
            const SizedBox(height: PosStyle.gap),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Fixed peso')),
                ButtonSegment(value: true, label: Text('Percentage')),
              ],
              selected: {_isPercent},
              onSelectionChanged: (selection) => setState(() {
                _isPercent = selection.single;
                _value = '';
              }),
            ),
            const SizedBox(height: PosStyle.gap),
            TextFormField(
              autofocus: true,
              style: PosStyle.money,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _isPercent ? 'Percentage (%)' : 'Amount (P)',
                errorText: _value.isNotEmpty && !isValid
                    ? 'Enter a valid amount'
                    : _isPercent && !validPercentage
                    ? 'Max 100%'
                    : null,
              ),
              onChanged: (v) => setState(() => _value = v),
            ),
            if (widget.needsPin) ...[
              const SizedBox(height: PosStyle.small),
              Text('Admin PIN required to apply', style: PosStyle.subtitle),
            ],
            const SizedBox(height: PosStyle.gap),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: isValid && validPercentage
                    ? () {
                        final cents = _amount(_value)!;
                        final label = _isPercent
                            ? '${_value.trim()}%'
                            : pesos(cents);
                        Navigator.pop(context, (
                          cents: cents,
                          isPercent: _isPercent,
                          label: label,
                        ));
                      }
                    : null,
                child: const Text('Apply'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// Pay sheet
// =========================================================================

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.total});
  final int total;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  final _cashController = TextEditingController();
  String _cash = '';
  String _customer = '';
  String _vehicle = '';
  bool _confirming = false;

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  static const _quickAmounts = [
    (label: 'Exact', value: -1), // special: use total
    (label: 'P100', value: 10000),
    (label: 'P200', value: 20000),
    (label: 'P500', value: 50000),
    (label: 'P1,000', value: 100000),
  ];

  @override
  Widget build(BuildContext context) {
    final cashCents = _amount(_cash);
    final total = widget.total;
    final change = cashCents != null ? cashCents - total : null;
    final canConfirm = !_confirming && cashCents != null && cashCents >= total;
    final isShort = cashCents != null && cashCents < total && _cash.isNotEmpty;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          PosStyle.inset,
          0,
          PosStyle.inset,
          MediaQuery.viewInsetsOf(context).bottom + PosStyle.inset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Total', style: PosStyle.subtitle),
            Text(pesos(total), style: PosStyle.grandTotal),
            const SizedBox(height: PosStyle.inset),
            TextField(
              controller: _cashController,
              autofocus: true,
              style: PosStyle.money,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Cash received'),
              onChanged: (v) => setState(() => _cash = v),
            ),
            if (isShort) ...[
              const SizedBox(height: PosStyle.small),
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_outlined,
                    color: PosStyle.error,
                    size: PosStyle.smallIcon,
                  ),
                  const SizedBox(width: PosStyle.small),
                  Text(
                    'Short by ${pesos(total - cashCents)}',
                    style: PosStyle.errorText,
                  ),
                ],
              ),
            ],
            const SizedBox(height: PosStyle.inset),
            Wrap(
              spacing: PosStyle.small,
              runSpacing: PosStyle.small,
              children: [
                for (final chip in _quickAmounts)
                  Builder(
                    builder: (context) {
                      final value = chip.value == -1 ? total : chip.value;
                      final selected = cashCents == value;
                      return SizedBox(
                        height: 48,
                        child: ChoiceChip(
                          label: Text(chip.label),
                          selected: selected,
                          showCheckmark: true,
                          checkmarkColor: PosStyle.white,
                          selectedColor: PosStyle.blue,
                          backgroundColor: PosStyle.white,
                          labelStyle: PosStyle.button.copyWith(
                            color: selected ? PosStyle.white : PosStyle.ink,
                          ),
                          side: BorderSide(
                            color: selected
                                ? PosStyle.blue
                                : const Color(0xFF9CA3AF),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onSelected: (_) {
                            final formatted = pesoInput(value);
                            _cashController.value = TextEditingValue(
                              text: formatted,
                              selection: TextSelection.collapsed(
                                offset: formatted.length,
                              ),
                            );
                            setState(() => _cash = formatted);
                          },
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: PosStyle.inset),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Add customer'),
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Name (optional)',
                  ),
                  onChanged: (value) => _customer = value,
                ),
                const SizedBox(height: PosStyle.small),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Motorcycle model / plate (optional)',
                  ),
                  onChanged: (value) => _vehicle = value,
                ),
              ],
            ),
            const SizedBox(height: PosStyle.inset),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Change', style: PosStyle.subtitle),
                      Text(
                        change != null && change >= 0 ? pesos(change) : '—',
                        style: PosStyle.grandTotal.copyWith(
                          color: change != null && change >= 0
                              ? PosStyle.success
                              : PosStyle.hint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: PosStyle.inset),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: canConfirm
                    ? () {
                        setState(() => _confirming = true);
                        Navigator.pop(context, (
                          cash: cashCents,
                          customer: _customer.trim().isEmpty
                              ? null
                              : _customer.trim(),
                          vehicle: _vehicle.trim().isEmpty
                              ? null
                              : _vehicle.trim(),
                        ));
                      }
                    : null,
                child: Text(_confirming ? 'Processing…' : 'Complete sale'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// Camera scanner (full-screen, continuous mode)
// =========================================================================

class _CashierScanner extends StatefulWidget {
  const _CashierScanner({
    required this.shopName,
    required this.onBarcode,
    required this.isAdmin,
    this.onAddProduct,
  });

  final String shopName;
  final Future<({String message, bool added})> Function(String) onBarcode;
  final bool isAdmin;
  final VoidCallback? onAddProduct;

  @override
  State<_CashierScanner> createState() => _CashierScannerState();
}

class _CashierScannerState extends State<_CashierScanner>
    with WidgetsBindingObserver {
  final _camera = MobileScannerController(detectionTimeoutMs: 350);
  String _status = '';
  bool _statusIsError = false;
  String? _lastBarcode;
  final _clock = Stopwatch()..start();
  int? _lastSeen;
  bool _torchOn = false;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_camera.start());
    } else {
      unawaited(_camera.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    super.dispose();
  }

  Future<void> _detect(BarcodeCapture capture) async {
    if (!mounted) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.isEmpty) continue;
      final now = _clock.elapsedMilliseconds;
      // 1.5 second debounce for same barcode
      final repeated =
          value == _lastBarcode && _lastSeen != null && now - _lastSeen! < 1500;
      _lastSeen = now;
      _lastBarcode = value;
      if (repeated) return;
      final result = await widget.onBarcode(value);
      if (!mounted) return;
      setState(() {
        _status = result.added
            ? 'Added: ${result.message.replaceFirst('Added: ', '')}'
            : result.message;
        _statusIsError = !result.added;
      });
      if (result.added) {
        HapticFeedback.mediumImpact();
      }
      return;
    }
  }

  void _toggleTorch() {
    _camera.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionDenied) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(widget.shopName),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: PosStyle.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.camera_alt_outlined,
                    color: Colors.white70,
                    size: 64,
                  ),
                  const SizedBox(height: PosStyle.gap),
                  const Text(
                    'Camera permission is required to scan barcodes.',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PosStyle.gap),
                  FilledButton(
                    onPressed: () {
                      // AppSettings.openAppSettings() – not available,
                      // so just pop back
                      Navigator.of(context).pop();
                    },
                    child: const Text('Open Settings'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Camera
            Positioned.fill(
              child: MobileScanner(
                controller: _camera,
                onDetect: (capture) => unawaited(_detect(capture)),
                errorBuilder: (_, error) {
                  if (error.errorCode ==
                      MobileScannerErrorCode.permissionDenied) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _permissionDenied = true);
                    });
                  }
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(PosStyle.inset),
                      child: Text(
                        'Camera unavailable. Go back to search by barcode.',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ),

            // Scan frame overlay
            Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white70, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            // Top bar: close + torch
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(PosStyle.inset),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close scanner',
                    ),
                    IconButton(
                      onPressed: _toggleTorch,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
                      tooltip: 'Toggle torch',
                    ),
                  ],
                ),
              ),
            ),

            // Bottom status
            if (_status.isNotEmpty)
              Positioned(
                bottom: PosStyle.roomy,
                left: PosStyle.inset,
                right: PosStyle.inset,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PosStyle.inset,
                    vertical: PosStyle.gap,
                  ),
                  decoration: BoxDecoration(
                    color: _statusIsError
                        ? PosStyle.errorTint.withValues(alpha: 0.95)
                        : PosStyle.successTint.withValues(alpha: 0.95),
                    borderRadius: PosStyle.cardRadius,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _statusIsError
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        color: _statusIsError
                            ? PosStyle.error
                            : PosStyle.success,
                      ),
                      const SizedBox(width: PosStyle.small),
                      Expanded(
                        child: Text(
                          _status,
                          style: TextStyle(
                            color: _statusIsError
                                ? PosStyle.error
                                : PosStyle.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_statusIsError && widget.isAdmin)
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onAddProduct?.call();
                          },
                          child: const Text('Add product'),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// Shared helper
// =========================================================================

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
