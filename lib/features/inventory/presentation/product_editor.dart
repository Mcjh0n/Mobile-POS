import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import 'inventory_screen.dart';

class ProductEditor extends ConsumerWidget {
  const ProductEditor({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => InventoryActionPage(
    child: id == null
        ? const _ProductForm()
        : ref
              .watch(inventoryProductsProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: OutlinedButton(
                    onPressed: () => ref.invalidate(inventoryProductsProvider),
                    child: const Text('Could not load product. Retry'),
                  ),
                ),
                data: (items) {
                  final item = items.where((item) => item.id == id).firstOrNull;
                  return item == null || item.cost == null
                      ? const Center(child: Text('Product unavailable.'))
                      : _ProductForm(key: ValueKey(id), product: item);
                },
              ),
  );
}

const _labels = [
  'Name',
  'Barcode',
  'Category',
  'Cost (P)',
  'Selling price (P)',
  'Stock',
  'Low stock alert at',
];

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({super.key, this.product});
  final Product? product;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  late final List<TextEditingController> _fields;
  final _reason = TextEditingController();
  String _stockReason = 'Count correction';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.product;
    final values = item == null
        ? ['', '', '', '', '', '0', '5']
        : [
            item.name,
            item.barcode,
            item.category,
            pesoInput(item.cost!),
            pesoInput(item.price),
            item.stock.toString(),
            item.lowStockLevel.toString(),
          ];
    _fields = values
        .map((value) => TextEditingController(text: value))
        .toList();
  }

  bool get _belowCost {
    final cost = double.tryParse(_fields[3].text.trim());
    final price = double.tryParse(_fields[4].text.trim());
    return cost != null && price != null && price < cost;
  }

  bool get _stockChanged =>
      widget.product != null &&
      int.tryParse(_fields[5].text.trim()) != widget.product!.stock;

  @override
  void dispose() {
    for (final field in [..._fields, _reason]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _scan() async {
    var detected = false;
    final value = await showPosDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          ref.read(shopNameProvider).asData?.value ?? defaultShopName,
        ),
        content: SizedBox(
          width: 360,
          height: 280,
          child: MobileScanner(
            errorBuilder: (_, _) => const Center(
              child: Text('Camera unavailable. Enter the barcode manually.'),
            ),
            onDetect: (capture) {
              if (detected ||
                  !context.mounted ||
                  ModalRoute.of(context)?.isCurrent != true) {
                return;
              }
              for (final barcode in capture.barcodes) {
                final value = barcode.rawValue;
                if (value == null || value.trim().isEmpty) continue;
                detected = true;
                Navigator.of(context).pop(value);
                break;
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (mounted && value != null) _fields[1].text = value;
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final product = Product.fromFields(
        _fields.map((field) => field.text).toList(),
      );
      final reason = widget.product == null
          ? 'Initial stock'
          : !_stockChanged
          ? ''
          : _stockReason == 'Other'
          ? _reason.text.trim()
          : _stockReason;
      await ref
          .read(inventoryRepositoryProvider)
          .save(product, id: widget.product?.id, reason: reason);
      if (mounted) context.go('/inventory');
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error) {
            FormatException() => error.message,
            InventoryException() => error.message,
            _ => 'Could not save product. Please try again.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: posPagePadding(context),
    children: [
      Text(
        widget.product == null ? 'Add product' : 'Edit product',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      for (var index = 0; index < _fields.length; index++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: _fields[index],
            enabled: !_busy,
            onChanged: index == 3 || index == 4 || index == 5
                ? (_) => setState(() {})
                : null,
            keyboardType: index >= 3
                ? TextInputType.numberWithOptions(decimal: index < 5)
                : TextInputType.text,
            decoration: InputDecoration(
              labelText: index == 5 && widget.product != null
                  ? 'Adjust / correct stock'
                  : _labels[index],
              helperText: index == 6
                  ? 'Item is marked LOW when stock is at or below this number'
                  : null,
              helperMaxLines: 3,
              suffixIcon: index == 1
                  ? IconButton(
                      tooltip: 'Scan barcode',
                      onPressed: _busy ? null : _scan,
                      icon: const Icon(Icons.qr_code_scanner_outlined),
                    )
                  : null,
            ),
          ),
        ),
      if (_belowCost)
        const Padding(
          padding: EdgeInsets.only(bottom: PosStyle.gap),
          child: PosChip(
            'Price is lower than cost, you will lose money on each sale.',
            tone: PosTone.low,
            icon: Icons.warning_amber_outlined,
            uppercase: false,
          ),
        ),
      if (_stockChanged)
        DropdownButtonFormField<String>(
          initialValue: _stockReason,
          decoration: const InputDecoration(
            labelText: 'Reason for stock change',
          ),
          items: [
            for (final reason in [
              'Damaged',
              'Lost',
              'Count correction',
              'Other',
            ])
              DropdownMenuItem(value: reason, child: Text(reason)),
          ],
          onChanged: _busy
              ? null
              : (reason) {
                  if (reason != null) setState(() => _stockReason = reason);
                },
        ),
      if (_stockChanged && _stockReason == 'Other')
        TextField(
          controller: _reason,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: 'Enter reason'),
        ),
      if (_error case final error?) ...[
        const SizedBox(height: 12),
        Text(error, style: PosStyle.errorText),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Save product'),
      ),
    ],
  );
}
