import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/db/app_database.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/product.dart';
import '../data/checkout_repository.dart';
import '../domain/receipt.dart';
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
  String _cash = '';
  bool _paying = false;
  Receipt? _receipt;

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
    return (message: 'Added ${product.name} ($quantity in cart)', added: true);
  }

  void _scan() {
    FocusManager.instance.primaryFocus?.unfocus();
    final shopName =
        ref.read(shopNameProvider).asData?.value ?? defaultShopName;
    Navigator.of(context).push<void>(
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
    try {
      final pin = needsPin ? await _requestPin(context) : null;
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
        _receipt = receipt;
      });
    } on CheckoutException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Could not save the sale. Please try again.');
    } finally {
      if (mounted) setState(() => _paying = false);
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
    final discount = _amount(_discount);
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Cashier', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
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
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Scan barcode',
              onPressed: _paying || !products.hasValue ? null : _scan,
              icon: const Icon(Icons.qr_code_scanner_outlined),
            ),
          ],
        ),
        products.when(
          data: (_) => matches.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    query.isEmpty
                        ? 'No products available.'
                        : 'No matching products.',
                  ),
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
                          product.stock - (_cart[product.id]?.quantity ?? 0);
                      return ListTile(
                        title: Text(product.name),
                        subtitle: Text(
                          '${product.barcode} | ${pesos(product.price)} | ${product.stock} in stock',
                        ),
                        trailing: IconButton(
                          tooltip: 'Add ${product.name}',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: _paying || remaining <= 0
                              ? null
                              : () {
                                  final result = _add(product);
                                  if (!result.added) _message(result.message);
                                },
                        ),
                      );
                    },
                  ),
                ),
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton.icon(
            onPressed: () => ref.invalidate(inventoryProductsProvider),
            icon: const Icon(Icons.refresh_outlined),
            label: const Text('Could not load products. Retry'),
          ),
        ),
        const Divider(height: 32),
        Text('Cart', style: theme.textTheme.titleLarge),
        if (_cart.isEmpty) const Text('Scan or add a product to start a sale.'),
        for (final entry in _cart.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(entry.value.product.name),
            subtitle: Text(
              '${entry.value.quantity} x ${pesos(entry.value.product.price)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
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
                          entry.value.quantity >= (byId[entry.key]?.stock ?? 0)
                      ? null
                      : () {
                          final result = _add(byId[entry.key]!);
                          if (!result.added) _message(result.message);
                        },
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  tooltip: 'Remove item',
                  onPressed: _paying
                      ? null
                      : () => setState(() => _cart.remove(entry.key)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        const Divider(height: 32),
        Text(
          cents == null
              ? 'Subtotal exceeds the limit.'
              : 'Subtotal  ${pesos(cents)}',
        ),
        const SizedBox(height: 12),
        _moneyField(
          'Discount (P)',
          _discount,
          (value) => _discount = value,
          error: discount == null
              ? 'Enter a valid peso amount.'
              : cents != null && discount > cents
              ? 'Discount exceeds subtotal.'
              : null,
        ),
        const SizedBox(height: 12),
        Text(
          'Total  ${total == null ? "--" : pesos(total)}',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _moneyField(
          'Cash received (P)',
          _cash,
          (value) => _cash = value,
          error: cash == null ? 'Enter a valid peso amount.' : null,
        ),
        const SizedBox(height: 12),
        Text(
          'Change / Sukli  ${total == null || cash == null || cash < total ? "--" : pesos(cash - total)}',
        ),
        if (_cash.isNotEmpty && cash != null && total != null && cash < total)
          Text(
            'Cash received is below the total.',
            style: TextStyle(color: theme.colorScheme.error),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: canPay && discount != null
              ? () => _checkout(
                  discount,
                  cash,
                  discount > 0 && session?.isAdmin != true,
                )
              : null,
          icon: const Icon(Icons.payments_outlined),
          label: Text(_paying ? 'Processing payment...' : 'Complete payment'),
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
      initialValue: value,
      enabled: !_paying,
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

Future<String?> _requestPin(BuildContext context) {
  var pin = '';
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Approve discount'),
        content: TextField(
          autofocus: true,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: const InputDecoration(labelText: 'Admin PIN'),
          onChanged: (value) => setState(() => pin = value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: pin.length == 4
                ? () => Navigator.pop(context, pin)
                : null,
            child: const Text('Approve'),
          ),
        ],
      ),
    ),
  );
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
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Camera unavailable. Go back to search by barcode.',
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_status, textAlign: TextAlign.center),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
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
