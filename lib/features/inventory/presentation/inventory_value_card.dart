import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/utils/money_format.dart';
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
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return AppCard(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: expanded ? AppSpace.md : AppSpace.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.inventoryValue, style: AppType.row)),
              if (!expanded && value != null && !loading && !unavailable) ...[
                const SizedBox(width: AppSpace.sm),
                Flexible(
                  child: Text(
                    pesos(value!.cost),
                    style: AppType.money.copyWith(fontSize: 18),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
              AppIconButton(
                tooltip: l10n.inventoryAboutValue,
                icon: Icons.info_outline,
                onPressed: () => _showExplanation(context),
              ),
              const SizedBox(width: AppSpace.xs),
              AppIconButton(
                tooltip: expanded
                    ? l10n.inventoryCollapseValue
                    : l10n.inventoryExpandValue,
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
              LoadingSkeleton(label: l10n.inventoryLoadingValue)
            else if (unavailable || value == null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.inventoryCouldNotLoadValue,
                    style: AppType.secondary,
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: AppSpace.sm),
                    AppButton(
                      label: l10n.inventoryRetry,
                      kind: AppButtonKind.secondary,
                      onPressed: onRetry,
                    ),
                  ],
                ],
              )
            else ...[
              Text(l10n.inventoryTotalCost, style: AppType.secondary),
              const SizedBox(height: AppSpace.xs),
              MoneyText(value!.cost),
              const SizedBox(height: AppSpace.md),
              _MoneyLine(
                label: l10n.inventoryRetailValue,
                centavos: value!.retail,
              ),
              const SizedBox(height: AppSpace.xs),
              _MoneyLine(
                label: l10n.inventoryPotentialProfit,
                centavos: value!.potentialProfit,
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                '${l10n.inventoryProductCount(value!.products)} · ${l10n.countUnits(value!.units)}',
                style: AppType.secondary,
              ),
              const SizedBox(height: AppSpace.sm),
              AppButton(
                label: l10n.inventoryViewByCategory,
                icon: Icons.bar_chart_outlined,
                kind: AppButtonKind.secondary,
                onPressed: () => _showCategories(context, value!),
              ),
              if (value!.missingCost > 0) ...[
                const SizedBox(height: AppSpace.sm),
                StatusChip(
                  label: l10n.inventoryMissingCostCount(value!.missingCost),
                  tone: StatusTone.warning,
                ),
                const SizedBox(height: AppSpace.xs),
                TextButton(
                  onPressed: onMissingCost,
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                  child: Text(l10n.inventoryViewNoCost),
                ),
              ],
              if (value!.negativeStock > 0) ...[
                const SizedBox(height: AppSpace.sm),
                StatusChip(
                  label: l10n.inventoryNegativeStockCount(value!.negativeStock),
                  tone: StatusTone.danger,
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _showExplanation(BuildContext context) => AppSheet.show<void>(
    context,
    title: appText(context).inventoryValue,
    aboveDockedNavigation: true,
    builder: (sheetContext) => Text(
      appText(sheetContext).inventoryValueExplanation,
      style: AppType.body,
    ),
  );

  Future<void> _showCategories(
    BuildContext context,
    InventoryValue totals,
  ) => AppSheet.show<void>(
    context,
    title: appText(context).inventoryValueByCategory,
    aboveDockedNavigation: true,
    builder: (_) {
      final l10n = appText(context);
      if (totals.categories.isEmpty) {
        return Text(l10n.inventoryNoStockOnHand, style: AppType.body);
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
                    '${l10n.inventoryProductCount(category.products)} · ${l10n.countUnits(category.units)}',
                    style: AppType.secondary,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MoneyLine(
                    label: l10n.inventoryRetailValue,
                    centavos: category.retail,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  LinearProgressIndicator(
                    value: maximum == 0 ? 0 : category.retail / maximum,
                    minHeight: AppSpace.sm,
                    borderRadius: AppSpace.pill,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MoneyLine(
                    label: l10n.inventoryTotalCost,
                    centavos: category.cost,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  LinearProgressIndicator(
                    value: maximum == 0 ? 0 : category.cost / maximum,
                    minHeight: AppSpace.xs,
                    borderRadius: AppSpace.pill,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  _MoneyLine(
                    label: l10n.inventoryPotentialProfit,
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
