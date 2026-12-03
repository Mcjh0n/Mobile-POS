import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/inventory_value.dart';
import '../domain/product.dart';

class InventoryValueCard extends StatelessWidget {
  const InventoryValueCard({
    super.key,
    required this.label,
    required this.value,
    required this.expanded,
    required this.onToggle,
    required this.onMissingCost,
    this.unavailable = false,
  });

  final String label;
  final InventoryValue? value;
  final bool expanded, unavailable;
  final VoidCallback? onToggle;
  final VoidCallback onMissingCost;

  @override
  Widget build(BuildContext context) {
    final totals = value;
    return PosSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: PosStyle.cardTitle)),
              IconButton(
                tooltip: 'About inventory value',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.info_outline),
                onPressed: () => showPosSheet<void>(
                  context: context,
                  builder: (_) => ListView(
                    shrinkWrap: true,
                    padding: PosStyle.page,
                    children: const [
                      Text('Inventory value', style: PosStyle.section),
                      SizedBox(height: PosStyle.gap),
                      Text(inventoryValueExplanation, style: PosStyle.body),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: expanded
                    ? 'Collapse inventory value'
                    : 'Expand inventory value',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                onPressed: onToggle,
              ),
            ],
          ),
          const Text('Total cost', style: PosStyle.subtitle),
          if (totals == null)
            Text(
              unavailable
                  ? 'Could not load inventory value.'
                  : 'Loading inventory value…',
            )
          else ...[
            Text(pesos(totals.cost), style: PosStyle.grandTotal),
            if (expanded) ...[
              const SizedBox(height: PosStyle.small),
              PosLabeledMoney('Retail value  ', pesos(totals.retail)),
              PosLabeledMoney(
                'Potential profit  ',
                pesos(totals.potentialProfit),
              ),
              const SizedBox(height: PosStyle.small),
              Text(
                '${posCount(totals.products, 'product')} · ${posCount(totals.units, 'unit')}',
                style: PosStyle.subtitle,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _showCategories(context, totals),
                  icon: const Icon(Icons.bar_chart_outlined),
                  label: const Text('By category'),
                ),
              ),
              if (totals.missingCost > 0)
                TextButton(
                  onPressed: onMissingCost,
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                  child: Text(
                    '${totals.missingCost} ${totals.missingCost == 1 ? 'product has' : 'products have'} '
                    'no cost price. Total cost may be too low. View products',
                    style: TextStyle(
                      color: PosStyle.low,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              if (totals.negativeStock > 0)
                Text(
                  '${posCount(totals.negativeStock, 'product')} with negative stock excluded.',
                  style: PosStyle.errorText,
                ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _showCategories(
    BuildContext context,
    InventoryValue totals,
  ) => showPosSheet<void>(
    context: context,
    builder: (_) => ListView(
      shrinkWrap: true,
      padding: PosStyle.page,
      children: [
        const Text('By category', style: PosStyle.section),
        const SizedBox(height: PosStyle.gap),
        if (totals.categories.isEmpty)
          const Text('No products with stock on hand.'),
        for (final category in totals.categories) ...[
          Text(category.name, style: PosStyle.cardTitle),
          Text(
            '${posCount(category.units, 'unit')} · ${pesos(category.cost)} · '
            '${(totals.cost == 0 ? 0.0 : category.cost * 100 / totals.cost).toStringAsFixed(1)}%',
            style: PosStyle.subtitle,
          ),
          const SizedBox(height: PosStyle.small),
          LinearProgressIndicator(
            value: totals.cost == 0 ? 0 : category.cost / totals.cost,
          ),
          const SizedBox(height: PosStyle.inset),
        ],
      ],
    ),
  );
}
