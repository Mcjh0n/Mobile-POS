import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/sales_range.dart';

class CashierSaleCard extends StatelessWidget {
  const CashierSaleCard({super.key, required this.sale});

  final CashierSaleTransaction sale;

  @override
  Widget build(BuildContext context) {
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
                    Text('Receipt #${sale.id}', style: AppType.row),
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
