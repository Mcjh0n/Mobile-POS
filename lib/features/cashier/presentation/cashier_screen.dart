import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/product.dart';
import '../data/checkout_repository.dart';
import '../domain/receipt.dart';
import 'cart_activity.dart';
import 'receipt_screen.dart';

class CashierScreen extends ConsumerStatefulWidget {
  const CashierScreen({super.key});

  @override
  ConsumerState<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends ConsumerState<CashierScreen> {
  final _cart = <int, ({Product product, int quantity})>{};
  String _search = '';
  String _discount = '';
  bool _percentageDiscount = false;
  String _cash = '';
  bool _paying = false;
  Receipt? _receipt;

  void _updateCartActivity() {
    ref
        .read(cartActivityProvider.notifier)
        .update(hasItems: _cart.isNotEmpty, paying: _paying);
  }

  void _remove(int id) {
    setState(() => _cart.remove(id));
    _updateCartActivity();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
    setState(() => _cart[id] = (product: product, quantity: quantity));
    _updateCartActivity();
    return (message: 'Added ${product.name} ($quantity in cart)', added: true);
  }

  void _scan() {
    FocusManager.instance.primaryFocus?.unfocus();
    final shopName =
        ref.read(shopNameProvider).asData?.value ?? defaultShopName;
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => _CashierScanner(
          shopName: shopName,
          onBarcode: (barcode) {
            final products = ref.read(inventoryProductsProvider).asData?.value;
            if (products == null) {
              return (message: 'Products are unavailable.', added: false);
            }
            for (final product in products) {
              if (product.barcode == barcode) return _add(product);
            }
            return (message: 'Barcode $barcode was not found.', added: false);
          },
        ),
      ),
    );
  }

  Future<void> _checkout(int discount, int cash, bool needsPin) async {
    if (_paying) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _paying = true);
    _updateCartActivity();
    try {
      final pin = needsPin
          ? await requestAdminPin(context, title: 'Approve discount')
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
          );
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _search = _discount = _cash = '';
        _percentageDiscount = false;
        _receipt = receipt;
      });
    } on CheckoutException catch (error) {
      if (mounted) {
        ref.invalidate(inventoryProductsProvider);
        _message(error.message);
      }
    } catch (_) {
      if (mounted) _message('Could not save the sale. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _paying = false);
        _updateCartActivity();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final receipt = _receipt;
    if (receipt != null) {
      return ReceiptScreen(
        receipt: receipt,
        onDone: () => setState(() => _receipt = null),
      );
    }

    final products = ref.watch(inventoryProductsProvider);
    final available = products.asData?.value ?? const <Product>[];
    final byId = {for (final product in available) product.id: product};
    final query = _search.trim().toLowerCase();
    final matches = available
        .where(
          (product) =>
              product.name.toLowerCase().contains(query) ||
              product.barcode.toLowerCase().contains(query),
        )
        .toList();
    final subtotal = _cart.values.fold(
      BigInt.zero,
      (sum, line) =>
          sum + BigInt.from(line.product.price) * BigInt.from(line.quantity),
    );
    final cents = subtotal.isValidInt ? subtotal.toInt() : null;
    final enteredDiscount = _amount(_discount);
    final validPercentage = enteredDiscount != null && enteredDiscount <= 10000;
    final discount = _percentageDiscount
        ? validPercentage && cents != null
              ? ((subtotal * BigInt.from(enteredDiscount) +
                            BigInt.from(5000)) ~/
                        BigInt.from(10000))
                    .toInt()
              : null
        : enteredDiscount;
    final cash = _amount(_cash);
    final total = cents != null && discount != null && discount <= cents
        ? cents - discount
        : null;
    final canPay =
        !_paying &&
        _cart.isNotEmpty &&
        total != null &&
        cash != null &&
        cash >= total;
    final theme = Theme.of(context);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: posPagePadding(context),
            children: [
              const Text('Cashier', style: PosStyle.greeting),
              const SizedBox(height: PosStyle.gap),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _search,
                      enabled: !_paying,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_outlined),
                        labelText: 'Search name or barcode',
                      ),
                      onChanged: (value) => setState(() => _search = value),
                    ),
                  ),
                  const SizedBox(width: PosStyle.small),
                  IconButton.filledTonal(
                    tooltip: 'Scan barcode',
                    onPressed: _paying || !products.hasValue ? null : _scan,
                    icon: const Icon(Icons.qr_code_scanner_outlined),
                  ),
                ],
              ),
              products.when(
                data: (_) => matches.isEmpty
                    ? PosState(
                        query.isEmpty
                            ? 'No products available.'
                            : 'No matching products.',
                        Icons.inventory_2_outlined,
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          shrinkWrap: true,
                          primary: false,
                          itemCount: matches.length,
                          itemBuilder: (context, index) {
                            final product = matches[index];
                            final remaining =
                                product.stock -
                                (_cart[product.id]?.quantity ?? 0);
                            return ListTile(
                              title: Text(
                                product.name,
                                style: PosStyle.cardTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text:
                                          '${product.barcode.isEmpty ? 'No barcode' : product.barcode} · ',
                                    ),
                                    TextSpan(
                                      text: pesos(product.price),
                                      style: PosStyle.inlineMoney,
                                    ),
                                    TextSpan(
                                      text: ' · ${product.stock} in stock',
                                    ),
                                  ],
                                ),
                                style: PosStyle.subtitle,
                              ),
                              trailing: IconButton(
                                constraints: const BoxConstraints.tightFor(
                                  width: PosStyle.target,
                                  height: PosStyle.target,
                                ),
                                tooltip: 'Add ${product.name}',
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: _paying || remaining <= 0
                                    ? null
                                    : () {
                                        final result = _add(product);
                                        if (!result.added) {
                                          _message(result.message);
                                        }
                                      },
                              ),
                            );
                          },
                        ),
                      ),
                loading: PosSkeleton.new,
                error: (_, _) => PosState(
                  'Could not load products.',
                  Icons.error_outline,
                  onRetry: () => ref.invalidate(inventoryProductsProvider),
                ),
              ),
              const Divider(height: PosStyle.sectionGap),
              Text('Cart', style: theme.textTheme.titleLarge),
              if (_cart.isEmpty)
                const Text('Scan or add a product to start a sale.'),
              for (final entry in _cart.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: PosStyle.gap),
                  child: PosSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.value.product.name,
                          style: PosStyle.cardTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        PosLabeledMoney(
                          '${entry.value.quantity} x ',
                          pesos(entry.value.product.price),
                        ),
                        Wrap(
                          children: [
                            IconButton(
                              tooltip: 'Decrease quantity',
                              onPressed: _paying || entry.value.quantity <= 1
                                  ? null
                                  : () {
                                      setState(
                                        () => _cart[entry.key] = (
                                          product: entry.value.product,
                                          quantity: entry.value.quantity - 1,
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            IconButton(
                              tooltip: 'Increase quantity',
                              onPressed:
                                  _paying ||
                                      entry.value.quantity >=
                                          (byId[entry.key]?.stock ?? 0)
                                  ? null
                                  : () {
                                      final result = _add(byId[entry.key]!);
                                      if (!result.added) {
                                        _message(result.message);
                                      }
                                    },
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                            IconButton(
                              tooltip: 'Remove item',
                              onPressed: _paying
                                  ? null
                                  : () => _remove(entry.key),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const Divider(height: PosStyle.sectionGap),
              if (cents == null)
                Text('Subtotal exceeds the limit.', style: PosStyle.errorText)
              else
                PosMoneyRow(label: 'Subtotal', amount: pesos(cents)),
              const SizedBox(height: PosStyle.gap),
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Fixed peso')),
                    ButtonSegment(value: true, label: Text('Percentage')),
                  ],
                  selected: {_percentageDiscount},
                  onSelectionChanged: _paying
                      ? null
                      : (selection) => setState(() {
                          _percentageDiscount = selection.single;
                          _discount = '';
                        }),
                ),
              ),
              const SizedBox(height: PosStyle.gap),
              _moneyField(
                _percentageDiscount ? 'Discount (%)' : 'Discount (P)',
                _discount,
                (value) => _discount = value,
                error: _percentageDiscount
                    ? validPercentage
                          ? null
                          : 'Enter 0 to 100% with up to two decimal places.'
                    : discount == null
                    ? 'Enter a valid peso amount.'
                    : cents != null && discount > cents
                    ? 'Discount exceeds subtotal.'
                    : null,
              ),
              if (_percentageDiscount && discount != null && discount > 0)
                PosMoneyRow(label: 'Discount amount', amount: pesos(discount)),
              const SizedBox(height: PosStyle.gap),
              _moneyField(
                'Cash received (P)',
                _cash,
                (value) => _cash = value,
                error: cash == null ? 'Enter a valid peso amount.' : null,
              ),
              const SizedBox(height: PosStyle.gap),
              PosMoneyRow(
                label: 'Change / Sukli',
                amount: total == null || cash == null || cash < total
                    ? '—'
                    : pesos(cash - total),
              ),
              if (_cash.isNotEmpty &&
                  cash != null &&
                  total != null &&
                  cash < total)
                Text(
                  'Cash received is below the total.',
                  style: PosStyle.errorText,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PosStyle.inset,
            PosStyle.small,
            PosStyle.inset,
            PosStyle.small,
          ),
          child: PosSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total', style: PosStyle.subtitle),
                          const SizedBox(height: PosStyle.small),
                          Text(
                            total == null ? '—' : pesos(total),
                            style: PosStyle.grandTotal,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: PosStyle.gap),
                    Flexible(
                      child: FilledButton.icon(
                        onPressed: canPay && discount != null
                            ? () => _checkout(
                                discount,
                                cash,
                                discount > 0 && session?.isAdmin != true,
                              )
                            : null,
                        icon: const Icon(Icons.payments_outlined),
                        label: Text(_paying ? 'Processing…' : 'Pay'),
                      ),
                    ),
                  ],
                ),
                if (!canPay && !_paying)
                  Padding(
                    padding: const EdgeInsets.only(top: PosStyle.small),
                    child: Text(
                      _cart.isEmpty
                          ? 'Add an item to pay'
                          : total == null
                          ? 'Check the discount amount'
                          : 'Enter enough cash to pay',
                      style: PosStyle.subtitle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _moneyField(
    String label,
    String value,
    ValueChanged<String> onChanged, {
    String? error,
  }) {
    return TextFormField(
      key: ValueKey(label),
      initialValue: value,
      enabled: !_paying,
      style: PosStyle.money,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, errorText: error),
      onChanged: (value) => setState(() => onChanged(value)),
    );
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

class _CashierScanner extends StatefulWidget {
  const _CashierScanner({required this.shopName, required this.onBarcode});

  final String shopName;
  final ({String message, bool added}) Function(String) onBarcode;

  @override
  State<_CashierScanner> createState() => _CashierScannerState();
}

class _CashierScannerState extends State<_CashierScanner> {
  final _camera = MobileScannerController(detectionTimeoutMs: 350);
  String _status = 'Scan a barcode to add it to the cart.';
  String? _lastBarcode;
  final _clock = Stopwatch()..start();
  int? _lastSeen;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    if (!mounted) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.isEmpty) continue;
      final now = _clock.elapsedMilliseconds;
      final repeated =
          value == _lastBarcode && _lastSeen != null && now - _lastSeen! < 1200;
      _lastSeen = now;
      _lastBarcode = value;
      if (repeated) return;
      final result = widget.onBarcode(value);
      setState(() => _status = result.message);
      if (result.added) HapticFeedback.mediumImpact();
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.shopName)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: MobileScanner(
                controller: _camera,
                onDetect: _detect,
                errorBuilder: (_, _) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(PosStyle.inset),
                    child: Text(
                      'Camera unavailable. Go back to search by barcode.',
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(PosStyle.inset),
              child: Text(_status, textAlign: TextAlign.center),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: PosStyle.gap),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done scanning'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
