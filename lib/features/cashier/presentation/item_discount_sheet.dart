import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../inventory/domain/product.dart';
import '../domain/item_discount.dart';

class ItemDiscountSheet extends StatefulWidget {
  const ItemDiscountSheet({
    super.key,
    required this.product,
    required this.quantity,
    required this.admin,
    this.current,
  });
  final Product product;
  final int quantity;
  final bool admin;
  final ItemDiscount? current;

  @override
  State<ItemDiscountSheet> createState() => _ItemDiscountSheetState();
}

class _ItemDiscountSheetState extends State<ItemDiscountSheet> {
  late bool percent = widget.current?.percent ?? true;
  late String? reason = widget.current?.reason;
  late final field = TextEditingController(
    text: widget.current == null ? '' : pesoInput(widget.current!.value),
  );
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gross = widget.product.price * widget.quantity;
    final value = ItemDiscount.parseValue(field.text);
    final discount = ItemDiscount(percent, value ?? 0, reason: reason);
    final valid = discount.valid(gross);
    final net = valid ? gross - discount.amount(gross) : gross;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.product.name, style: PosStyle.cardTitle),
            SegmentedButton<bool>(
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(48, 48)),
              ),
              segments: const [
                ButtonSegment(value: false, label: Text('Fixed peso')),
                ButtonSegment(value: true, label: Text('Percentage')),
              ],
              selected: {percent},
              onSelectionChanged: (v) => setState(() {
                percent = v.single;
                field.clear();
              }),
            ),
            TextField(
              controller: field,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: percent ? 'Discount (%)' : 'Discount (P)',
                errorText: value != null && value > 0 && !valid
                    ? 'Discount too large'
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final rate in [5, 10, 15])
                  ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text('$rate%'),
                    onPressed: () => Navigator.pop(
                      context,
                      ItemDiscount(true, rate * 100, reason: reason),
                    ),
                  ),
              ],
            ),
            const Text('Reason (optional)', style: PosStyle.body),
            Wrap(
              spacing: 8,
              children: [
                for (final option in ItemDiscount.reasons)
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(option),
                    selected: reason == option,
                    onSelected: (on) =>
                        setState(() => reason = on ? option : null),
                  ),
              ],
            ),
            Text('${pesos(gross)} → ${pesos(net)}', style: PosStyle.money),
            if (valid &&
                widget.admin &&
                net < (widget.product.cost ?? 0) * widget.quantity)
              const Text('Net unit price is below cost.', style: PosStyle.body),
            FilledButton(
              onPressed: valid ? () => Navigator.pop(context, discount) : null,
              child: const Text('Apply'),
            ),
            TextButton(
              onPressed: widget.current == null
                  ? null
                  : () => Navigator.pop(context, const ItemDiscount(false, 0)),
              child: const Text('Remove'),
            ),
          ],
        ),
      ),
    );
  }
}
