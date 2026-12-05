import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/sales_report.dart';
import '../domain/sales_range.dart';

class CashierSaleCard extends StatelessWidget {
  const CashierSaleCard({super.key, required this.sale});

  final CashierSaleTransaction sale;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final reversalLabel = switch (sale.reversal) {
      SaleReversal.voided => l10n.saleVoided,
      SaleReversal.refunded => l10n.saleRefunded,
      null => l10n.salesPaidStatus,
    };
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(sale.createdAt));
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(sale.createdAt);
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppSpace.card,
        onTap: () => context.push('/sales/${sale.id}'),
        child: Padding(
          padding: AppSpace.page,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: AppSpace.icon,
                color: AppColors.info,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.salesReceiptNumber(sale.id), style: AppType.row),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      '$date · $time · ${sale.cashier}',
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
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
