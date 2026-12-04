import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    final products = ref.watch(inventoryProductsProvider);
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
                Expanded(
                  child: Text(
                    'Ready for the next customer',
                    style: AppType.section,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.md),
        Row(
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: AppButton(
                label: 'New sale',
                onPressed: () => context.go('/cashier'),
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Add expense',
                kind: AppButtonKind.secondary,
                onPressed: () => context.push('/expenses'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        AppSectionHeader(
          title: 'Low stock',
          action: AppButton(
            label: 'More',
            kind: AppButtonKind.text,
            onPressed: () => showLowStockAlerts(context),
          ),
        ),
        products.when(
          skipLoadingOnRefresh: false,
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: 'Could not load inventory.',
            retry: () => ref.invalidate(inventoryProductsProvider),
          ),
          data: (items) {
            final low = items.where((item) => item.isLow).take(3);
            if (low.isEmpty) {
              return const _HomeEmpty(
                message: 'No low-stock items.',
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
          title: 'Recent sales',
          action: AppButton(
            label: 'More',
            kind: AppButtonKind.text,
            onPressed: () => context.go('/sales'),
          ),
        ),
        recent.when(
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: 'Could not load recent sales.',
            retry: () {
              if (admin) {
                ref.invalidate(adminRecent);
              } else {
                ref.invalidate(cashierRecent);
              }
            },
          ),
          data: (cards) => cards.isEmpty
              ? const _HomeEmpty(
                  message: 'No sales yet.',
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
    final provider = salesReportProvider(SalesPeriod.daily);
    return ref
        .watch(provider)
        .when(
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: 'Could not load today’s sales.',
            retry: () => ref.invalidate(provider),
          ),
          data: (report) {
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
              label: 'Sales today',
              centavos: report.total,
              details: [
                if (report.adminProfit case final profit?)
                  ('Est. profit today', profit.profit),
                if (expenses != null) ('Expenses today', expenses),
                if (value != null) ('Inventory value', value.cost),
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
