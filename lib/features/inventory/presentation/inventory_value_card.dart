import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/inventory_value.dart';

class InventoryValueCard extends StatelessWidget {
  const InventoryValueCard({
    super.key,
    required this.value,
    required this.expanded,
    required this.onToggle,
    required this.onMissingCost,
    this.onRetry,
    this.loading = false,
    this.unavailable = false,
  });

  final InventoryValue? value;
  final bool expanded;
  final bool loading;
  final bool unavailable;
  final VoidCallback? onToggle;
  final VoidCallback onMissingCost;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Inventory value', style: AppType.section)),
            AppIconButton(
              tooltip: 'About inventory value',
              icon: Icons.info_outline,
              onPressed: () => _showExplanation(context),
            ),
            const SizedBox(width: AppSpace.xs),
            AppIconButton(
              tooltip: expanded
                  ? 'Collapse inventory value'
                  : 'Expand inventory value',
              icon: expanded
                  ? Icons.expand_less_outlined
                  : Icons.expand_more_outlined,
              onPressed: onToggle,
            ),
          ],
        ),
        if (expanded) ...[
          const SizedBox(height: AppSpace.md),
          if (loading)
            const LoadingSkeleton(label: 'Loading inventory value')
          else if (unavailable || value == null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Could not load inventory value.',
                  style: AppType.secondary,
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: AppSpace.sm),
                  AppButton(
                    label: 'Retry',
                    kind: AppButtonKind.secondary,
                    onPressed: onRetry,
                  ),
                ],
              ],
            )
          else ...[
            Text('Total cost', style: AppType.secondary),
            const SizedBox(height: AppSpace.xs),
            MoneyText(value!.cost),
            const SizedBox(height: AppSpace.md),
            _MoneyLine(label: 'Retail value', centavos: value!.retail),
            const SizedBox(height: AppSpace.xs),
            _MoneyLine(
              label: 'Potential profit',
              centavos: value!.potentialProfit,
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              '${posCount(value!.products, 'product')} · ${posCount(value!.units, 'unit')}',
              style: AppType.secondary,
            ),
            const SizedBox(height: AppSpace.sm),
            AppButton(
              label: 'View by category',
              icon: Icons.bar_chart_outlined,
              kind: AppButtonKind.secondary,
              onPressed: () => _showCategories(context, value!),
            ),
            if (value!.missingCost > 0) ...[
              const SizedBox(height: AppSpace.sm),
              StatusChip(
                label:
                    '${posCount(value!.missingCost, 'product')} without a cost price',
                tone: StatusTone.warning,
              ),
              const SizedBox(height: AppSpace.xs),
              TextButton(
                onPressed: onMissingCost,
                style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                child: const Text('View products with no cost'),
              ),
            ],
            if (value!.negativeStock > 0) ...[
              const SizedBox(height: AppSpace.sm),
              StatusChip(
                label:
                    '${posCount(value!.negativeStock, 'product')} with negative stock excluded',
                tone: StatusTone.danger,
              ),
            ],
          ],
        ],
      ],
    ),
  );

  Future<void> _showExplanation(BuildContext context) => AppSheet.show<void>(
    context,
    title: 'Inventory value',
    aboveDockedNavigation: true,
    builder: (_) => const Text(inventoryValueExplanation, style: AppType.body),
  );

  Future<void> _showCategories(
    BuildContext context,
    InventoryValue totals,
  ) => AppSheet.show<void>(
    context,
    title: 'Inventory value by category',
    aboveDockedNavigation: true,
    builder: (_) {
      if (totals.categories.isEmpty) {
        return const Text(
          'No products with stock on hand.',
          style: AppType.body,
        );
      }
      final maximum = totals.categories.fold<int>(
        0,
        (max, item) => item.retail > max ? item.retail : max,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final category in totals.categories) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(category.name, style: AppType.row),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    '${posCount(category.products, 'product')} · ${posCount(category.units, 'unit')}',
                    style: AppType.secondary,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MoneyLine(label: 'Retail value', centavos: category.retail),
                  const SizedBox(height: AppSpace.xs),
                  LinearProgressIndicator(
                    value: maximum == 0 ? 0 : category.retail / maximum,
                    minHeight: AppSpace.sm,
                    borderRadius: AppSpace.pill,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MoneyLine(label: 'Total cost', centavos: category.cost),
                  const SizedBox(height: AppSpace.xs),
                  LinearProgressIndicator(
                    value: maximum == 0 ? 0 : category.cost / maximum,
                    minHeight: AppSpace.xs,
                    borderRadius: AppSpace.pill,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MoneyLine(
                    label: 'Potential profit',
                    centavos: category.retail - category.cost,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),
          ],
        ],
      );
    },
  );
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine({required this.label, required this.centavos});
  final String label;
  final int centavos;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: AppType.secondary)),
      MoneyText(centavos),
    ],
  );
}
