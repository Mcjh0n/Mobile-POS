import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../expenses/data/expense_repository.dart';
import '../domain/sales_range.dart';

class SalesOverviewCard extends ConsumerWidget {
  const SalesOverviewCard({super.key, required this.data});

  final RangeSalesReport data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
    final profit = data.adminProfit;
    final expense = ref.watch(
      expenseTotalProvider((
        start: data.range.start ?? DateTime(2000),
        end: data.range.end,
      )),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppColors.hero,
        borderRadius: AppSpace.card,
        boxShadow: AppColors.heroShadow,
      ),
      child: Padding(
        padding: AppSpace.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: AppSpace.xs),
                  child: Icon(
                    Icons.show_chart_outlined,
                    size: 22,
                    color: AppColors.moneyNetSalesDark,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.salesNetSales,
                        style: AppType.body.copyWith(color: AppColors.surface),
                      ),
                      MoneyText(data.total, color: AppColors.moneyNetSalesDark),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              l10n.salesTransactionCount(data.count),
              style: AppType.secondary.copyWith(color: AppColors.surface),
            ),
            if (profit != null) ...[
              const SizedBox(height: AppSpace.md),
              const Divider(color: AppColors.border),
              FinancialMetricLine(
                label: l10n.salesEstimatedProfit,
                centavos: profit.profit,
                tone: FinancialTone.profit,
                onDark: true,
              ),
              _MarginLine(
                label: l10n.salesMargin,
                value: profit.marginPercent(data.total) == null
                    ? '—'
                    : '${profit.marginPercent(data.total)!.toStringAsFixed(1)}%',
                negative: profit.profit < 0,
              ),
              expense.when(
                loading: () => _HeroLine(
                  label: l10n.salesExpenses,
                  value: l10n.salesLoading,
                ),
                error: (_, _) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.salesCouldNotLoadExpenses,
                        style: AppType.secondary.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(
                        expenseTotalProvider((
                          start: data.range.start ?? DateTime(2000),
                          end: data.range.end,
                        )),
                      ),
                      child: Text(l10n.saleRetry),
                    ),
                  ],
                ),
                data: (amount) => Column(
                  children: [
                    FinancialMetricLine(
                      label: l10n.salesExpenses,
                      centavos: amount,
                      tone: FinancialTone.expenses,
                      onDark: true,
                    ),
                    FinancialMetricLine(
                      label: l10n.salesNetAfterExpenses,
                      centavos: profit.profit - amount,
                      tone: FinancialTone.netAfterExpenses,
                      onDark: true,
                    ),
                  ],
                ),
              ),
            ],
            if (profit != null && profit.noCostItems > 0) ...[
              const SizedBox(height: AppSpace.sm),
              StatusChip(
                label: l10n.salesItemsWithoutCost(profit.noCostItems),
                tone: StatusTone.warning,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => context.go('/inventory'),
                  child: Text(l10n.salesFixInInventory),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroLine extends StatelessWidget {
  const _HeroLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.sm),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppType.body.copyWith(color: AppColors.surface),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Text(
            value,
            style: AppType.money.copyWith(
              fontSize: AppType.row.fontSize,
              color: AppColors.surface,
            ),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

class _MarginLine extends StatelessWidget {
  const _MarginLine({
    required this.label,
    required this.value,
    required this.negative,
  });

  final String label;
  final String value;
  final bool negative;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.sm),
    child: Row(
      children: [
        Icon(
          negative ? Icons.trending_down_outlined : Icons.percent_outlined,
          size: 18,
          color: negative
              ? AppColors.moneyExpenseDark
              : AppColors.moneyProfitDark,
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Text(
            label,
            style: AppType.secondary.copyWith(color: AppColors.surface),
          ),
        ),
        Text(
          value,
          style: AppType.money.copyWith(
            fontSize: AppType.row.fontSize,
            color: negative
                ? AppColors.moneyExpenseDark
                : AppColors.moneyProfitDark,
          ),
          textAlign: TextAlign.end,
        ),
      ],
    ),
  );
}
