import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/stock_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import 'inventory_error.dart';

Future<StockChange?> openQuickAddStock(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  final change = await showPosSheet<StockChange>(
    context: context,
    builder: (_) => QuickAddStockSheet(product: product),
  );
  if (change == null) return null;
  if (!context.mounted) return change;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          content: Text(
            'Added ${change.quantity} to ${change.productName} (now ${change.stock})',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _undoRestock(context, ref, change.logId),
          ),
        ),
      );
  });
  return change;
}

Future<void> _undoRestock(
  BuildContext context,
  WidgetRef ref,
  int logId,
) async {
  try {
    final change = await ref
        .read(inventoryRepositoryProvider)
        .undoRestock(logId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Restock undone for ${change.productName} (now ${change.stock})',
        ),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    showInventoryError(context, error);
  }
}

class QuickAddStockSheet extends ConsumerStatefulWidget {
  const QuickAddStockSheet({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<QuickAddStockSheet> createState() => _QuickAddStockSheetState();
}

class _QuickAddStockSheetState extends ConsumerState<QuickAddStockSheet> {
  final _quantity = TextEditingController(text: '5');
  final _note = TextEditingController();
  final _newCost = TextEditingController();
  bool _saving = false;
  String? _error;

  int get _amount => int.tryParse(_quantity.text) ?? 0;
  bool get _validStock =>
      _amount > 0 &&
      _amount <= StockRepository.maxStock &&
      _amount <= StockRepository.maxStock - widget.product.stock;

  String? get _inputHint {
    if (_amount == 0) return 'Choose or enter an amount to continue.';
    if (_amount > StockRepository.maxStock) {
      return 'Enter no more than 100,000 units.';
    }
    if (_amount > StockRepository.maxStock - widget.product.stock) {
      return 'Stock cannot exceed 100,000 units.';
    }
    return null;
  }

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    _newCost.dispose();
    super.dispose();
  }

  void _add(int amount) {
    final next = _amount + amount;
    _quantity.text = next.toString();
    setState(() => _error = null);
  }

  Future<void> _save() async {
    final amount = _amount;
    if (amount < 1 || amount > StockRepository.maxStock) {
      setState(() => _error = 'Enter a quantity from 1 to 100,000.');
      return;
    }
    if (amount > StockRepository.maxStock - widget.product.stock) {
      setState(() => _error = 'Stock cannot exceed 100,000 units.');
      return;
    }
    if (amount > 1000) {
      final confirmed = await showPosDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Confirm large restock'),
          content: Text('Add $amount units to ${widget.product.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm restock'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    int? newCost;
    if (_newCost.text.trim().isNotEmpty) {
      try {
        newCost = centavosFromPesoInput(_newCost.text.trim(), label: 'Cost');
      } on FormatException catch (error) {
        setState(() => _error = error.message);
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final change = await ref
          .read(inventoryRepositoryProvider)
          .restock(
            productId: widget.product.id!,
            quantity: amount,
            note: _note.text,
            newCost: newCost,
          );
      if (mounted) Navigator.pop(context, change);
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final newStock = widget.product.stock + _amount;
    final differs =
        _newCost.text.trim().isNotEmpty &&
        widget.product.cost != null &&
        () {
          try {
            return centavosFromPesoInput(_newCost.text.trim()) !=
                widget.product.cost;
          } on FormatException {
            return false;
          }
        }();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: PosStyle.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.product.name, style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            Text('Now: ${widget.product.stock}', style: PosStyle.subtitle),
            const SizedBox(height: PosStyle.gap),
            Wrap(
              spacing: PosStyle.small,
              runSpacing: PosStyle.small,
              children: [
                for (final amount in [1, 5, 10, 20])
                  OutlinedButton(
                    onPressed: _saving ? null : () => _add(amount),
                    child: Text('+$amount'),
                  ),
              ],
            ),
            const SizedBox(height: PosStyle.gap),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Decrease quantity',
                  onPressed: _saving || _amount == 0 ? null : () => _add(-1),
                  icon: const Icon(Icons.remove),
                  constraints: const BoxConstraints.tightFor(
                    width: PosStyle.target,
                    height: PosStyle.target,
                  ),
                ),
                const SizedBox(width: PosStyle.gap),
                SizedBox(
                  width: 112,
                  child: Column(
                    children: [
                      Text('Quantity', style: PosStyle.fieldLabel),
                      const SizedBox(height: PosStyle.ring),
                      TextField(
                        controller: _quantity,
                        enabled: !_saving,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: PosStyle.money,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() => _error = null),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: PosStyle.gap),
                IconButton.filledTonal(
                  tooltip: 'Increase quantity',
                  onPressed: _saving ? null : () => _add(1),
                  icon: const Icon(Icons.add),
                  constraints: const BoxConstraints.tightFor(
                    width: PosStyle.target,
                    height: PosStyle.target,
                  ),
                ),
              ],
            ),
            const SizedBox(height: PosStyle.gap),
            Text(
              '${widget.product.stock} → $newStock',
              textAlign: TextAlign.center,
              style: PosStyle.cardTitle,
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Add note'),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Note', style: PosStyle.fieldLabel),
                ),
                TextField(
                  controller: _note,
                  enabled: !_saving,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Supplier or delivery receipt',
                  ),
                ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Update cost price'),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('New cost price', style: PosStyle.fieldLabel),
                ),
                TextField(
                  controller: _newCost,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: const InputDecoration(prefixText: 'P '),
                  onChanged: (_) => setState(() => _error = null),
                ),
                if (differs)
                  const Padding(
                    padding: EdgeInsets.only(
                      top: PosStyle.small,
                      bottom: PosStyle.gap,
                    ),
                    child: PosChip(
                      'New cost differs from the current cost.',
                      tone: PosTone.low,
                      icon: Icons.warning_amber_outlined,
                      uppercase: false,
                    ),
                  ),
              ],
            ),
            if ((_error ?? _inputHint) case final error?) ...[
              const SizedBox(height: PosStyle.small),
              Text(error, style: PosStyle.errorText),
            ],
            const SizedBox(height: PosStyle.gap),
            FilledButton(
              onPressed: _saving || !_validStock ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Add $_amount stock'),
            ),
          ],
        ),
      ),
    );
  }
}
