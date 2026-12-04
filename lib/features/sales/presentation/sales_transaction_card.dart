import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/sales_report.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String saleDateTime(BuildContext context, DateTime date) {
  final time = MaterialLocalizations.of(context)
      .formatTimeOfDay(TimeOfDay.fromDateTime(date));
  final day = '${_months[date.month - 1]} ${date.day}';
  return '$day, ${date.year} · $time';
}

class SaleCard extends StatelessWidget {
  const SaleCard({super.key, required this.sale, this.adminProfit});

  final SaleTransaction sale;
  final AdminSaleProfit? adminProfit;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: InkWell(
      borderRadius: AppSpace.card,
      onTap: () => context.push('/sales/${sale.id}'),
      child: Padding(
        padding: AppSpace.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text('Receipt #${sale.id}', style: AppType.row),
                ),
                MoneyText(sale.total),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              '${saleDateTime(context, sale.createdAt)} · ${sale.cashier}',
              style: AppType.secondary,
            ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              children: [
                StatusChip(
                  label: sale.reversal?.label ?? 'Paid',
                  tone: sale.reversal == null
                      ? StatusTone.success
                      : StatusTone.danger,
                ),
                AppBadge(
                  label: posCount(sale.quantity, 'item'),
                  foreground: AppColors.secondary,
                  background: AppColors.background,
                ),
                if (adminProfit != null)
                  AppBadge(
                    label: 'Est. profit ${pesos(adminProfit!.profit)}',
                    icon: Icons.insights_outlined,
                    foreground: adminProfit!.profit < 0
                        ? AppColors.danger
                        : AppColors.success,
                    background: adminProfit!.profit < 0
                        ? AppColors.dangerSurface
                        : AppColors.successSurface,
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
