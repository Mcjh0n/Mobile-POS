import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/product.dart';
import '../../inventory/domain/inventory_value.dart';
import '../../settings/data/settings_repository.dart';
import '../../inventory/presentation/quick_add_stock_sheet.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/domain/sales_report.dart';
import '../../sales/domain/sales_range.dart';
import '../../sales/presentation/cashier_sale_card.dart';
import '../../sales/presentation/sales_transaction_card.dart';
import '../../expenses/data/expense_repository.dart';

part 'low_stock_alerts.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
    final products = ref.watch(homeLowStockProvider);
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final day = localDay(DateTime.now());
    final cashierRecent = cashierSalesProvider(
      SalesRange(nextDay(day, -6), day),
    );
    final adminRecent = salesReportProvider(SalesPeriod.total);
    final recent = admin
        ? ref
              .watch(adminRecent)
              .whenData(
                (report) => <Widget>[
                  for (final sale in report.transactions.take(3))
                    SaleCard(sale: sale),
                ],
              )
        : ref
              .watch(cashierRecent)
              .whenData(
                (report) => <Widget>[
                  for (final sale in report.transactions.take(3))
                    CashierSaleCard(sale: sale),
                ],
              );
    return ListView(
      padding: posPagePadding(context),
      children: [
        if (admin)
          _HomeHero(day: day)
        else
          AppCard(
            child: Row(
              spacing: AppSpace.md,
              children: [
                const Icon(
                  Icons.point_of_sale_outlined,
                  size: AppSpace.xl,
                  color: AppColors.info,
                ),
                Expanded(child: Text(l10n.homeReady, style: AppType.section)),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.md),
        Row(
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: AppButton(
                label: l10n.homeNewSale,
                onPressed: () => context.go('/cashier'),
              ),
            ),
            Expanded(
              child: AppButton(
                label: l10n.homeAddExpense,
                kind: AppButtonKind.secondary,
                onPressed: () => context.push('/expenses'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        AppSectionHeader(
          title: l10n.homeLowStock,
          action: AppButton(
            label: l10n.homeMore,
            kind: AppButtonKind.text,
            onPressed: () => context.go('/inventory?stock=low'),
          ),
        ),
        products.when(
          skipLoadingOnRefresh: false,
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: l10n.homeCouldNotLoadInventory,
            retry: () => ref.invalidate(homeLowStockProvider),
          ),
          data: (items) {
            final low = items;
            if (low.isEmpty) {
              return _HomeEmpty(
                message: l10n.homeNoLowStockItems,
                icon: Icons.inventory_2_outlined,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                for (final item in low)
                  _LowStockCard(
                    item,
                    onRestock: admin
                        ? () => openQuickAddStock(context, ref, item)
                        : null,
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpace.xl),
        AppSectionHeader(
          title: l10n.homeRecentSales,
          action: AppButton(
            label: l10n.homeMore,
            kind: AppButtonKind.text,
            onPressed: () => context.go('/sales'),
          ),
        ),
        recent.when(
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: l10n.homeCouldNotLoadRecentSales,
            retry: () {
              if (admin) {
                ref.invalidate(adminRecent);
              } else {
                ref.invalidate(cashierRecent);
              }
            },
          ),
          data: (cards) => cards.isEmpty
              ? _HomeEmpty(
                  message: l10n.homeNoSalesYet,
                  icon: Icons.receipt_long_outlined,
                )
              : Column(spacing: AppSpace.md, children: cards),
        ),
      ],
    );
  }
}

class _HomeHero extends ConsumerWidget {
  const _HomeHero({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
    final provider = salesReportProvider(SalesPeriod.daily);
    return ref
        .watch(provider)
        .when(
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: l10n.homeCouldNotLoadTodaySales,
            retry: () => ref.invalidate(provider),
          ),
          data: (report) {
            final profit = report.adminProfit;
            final expenses = ref
                .watch(expenseTotalProvider((start: day, end: day)))
                .asData
                ?.value;
            final showValue =
                ref.watch(inventoryDisplayProvider).value?.showOnHome == true;
            final value = showValue
                ? ref
                      .watch(inventoryValueProvider(allInventoryValue))
                      .asData
                      ?.value
                : null;
            return AppHeroCard(
              label: l10n.homeSalesToday,
              centavos: report.total,
              details: [
                if (profit != null)
                  FinancialMetric(
                    label: l10n.homeProfitToday,
                    centavos: profit.profit,
                    tone: FinancialTone.profit,
                  ),
                if (expenses != null)
                  FinancialMetric(
                    label: l10n.homeExpensesToday,
                    centavos: expenses,
                    tone: FinancialTone.expenses,
                  ),
                if (profit != null && expenses != null)
                  FinancialMetric(
                    label: l10n.salesNetAfterExpenses,
                    centavos: profit.profit - expenses,
                    tone: FinancialTone.netAfterExpenses,
                  ),
                if (value != null)
                  FinancialMetric(
                    label: l10n.homeInventoryValue,
                    centavos: value.cost,
                    tone: FinancialTone.neutral,
                  ),
              ],
            );
          },
        );
  }
}

class _HomeEmpty extends StatelessWidget {
  const _HomeEmpty({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      spacing: AppSpace.sm,
      children: [
        Icon(icon, size: AppSpace.icon, color: AppColors.secondary),
        Expanded(child: Text(message, style: AppType.body)),
      ],
    ),
  );
}
