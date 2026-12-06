import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/sales_report.dart';

String saleDateTime(BuildContext context, DateTime date) {
  final locale = appText(context).localeName;
  return DateFormat.yMMMd(locale).add_jm().format(date);
}

class SaleCard extends StatelessWidget {
  const SaleCard({super.key, required this.sale, this.adminProfit});

  final SaleTransaction sale;
  final AdminSaleProfit? adminProfit;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final reversalLabel = switch (sale.reversal) {
      SaleReversal.voided => l10n.saleVoided,
      SaleReversal.refunded => l10n.saleRefunded,
      null => l10n.salesPaidStatus,
    };
    return AppCard(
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
                    child: Text(
                      l10n.salesReceiptNumber(sale.id),
                      style: AppType.row,
                    ),
                  ),
                  MoneyText(sale.total, color: AppColors.moneyNetSalesLight),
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
                    label: reversalLabel,
                    tone: sale.reversal == null
                        ? StatusTone.success
                        : StatusTone.danger,
                  ),
                  AppBadge(
                    label: l10n.salesItemCount(sale.quantity),
                    foreground: AppColors.secondary,
                    background: AppColors.background,
                  ),
                  if (adminProfit != null)
                    AppBadge(
                      label: l10n.salesEstimatedProfitAmount(
                        pesos(adminProfit!.profit),
                      ),
                      icon: adminProfit!.profit < 0
                          ? Icons.trending_down_outlined
                          : Icons.trending_up_outlined,
                      foreground: adminProfit!.profit < 0
                          ? AppColors.moneyExpenseLight
                          : AppColors.moneyProfitLight,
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
}
