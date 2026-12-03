import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/product.dart';
import '../../inventory/domain/inventory_value.dart';
import '../../settings/data/settings_repository.dart';
import '../../inventory/presentation/quick_add_stock_sheet.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/domain/sales_report.dart';
import '../../sales/domain/sales_range.dart';
import '../../sales/presentation/sales_screen.dart';
import '../../expenses/data/expense_repository.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(inventoryProductsProvider);
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final today = admin
        ? ref.watch(salesReportProvider(SalesPeriod.daily))
        : null;
    final day = localDay(DateTime.now());
    final cashierRecent = cashierSalesProvider(
      SalesRange(nextDay(day, -6), day),
    );
    final adminRecent = salesReportProvider(SalesPeriod.total);
    final recent = admin
        ? ref.watch(adminRecent).whenData((report) => report.transactions)
        : ref.watch(cashierRecent).whenData((report) => report.transactions);
    return ListView(
      padding: posPagePadding(context),
      children: [
        if (today != null)
          today.when(
            loading: PosSkeleton.new,
            error: (_, _) => PosState(
              'Could not load today’s sales.',
              Icons.error_outline,
              onRetry: () =>
                  ref.invalidate(salesReportProvider(SalesPeriod.daily)),
            ),
            data: (report) => PosSurface(
              hero: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sales today'),
                  Text(pesos(report.total), style: PosStyle.heroTotal),
                  const SizedBox(height: PosStyle.small),
                  Text(posCount(report.count, 'transaction')),
                  if (admin && report.adminProfit != null)
                    Text(
                      'Est. profit today ${pesos(report.adminProfit!.profit)}',
                      style: PosStyle.body.copyWith(
                        color: const Color(0xFFE5E7EB),
                      ),
                    ),
                  if (admin &&
                      ref.watch(inventoryDisplayProvider).value?.showOnHome ==
                          true)
                    if (ref
                            .watch(inventoryValueProvider(allInventoryValue))
                            .asData
                            ?.value
                        case final inventory?)
                      Text(
                        'Inventory value ${pesos(inventory.cost)}',
                        style: PosStyle.body.copyWith(color: PosStyle.white),
                      ),
                  if (admin)
                    Consumer(
                      builder: (context, ref, _) {
                        final date = DateTime(
                          DateTime.now().year,
                          DateTime.now().month,
                          DateTime.now().day,
                        );
                        final expenses = ref.watch(
                          expenseTotalProvider((start: date, end: date)),
                        );
                        return expenses.maybeWhen(
                          data: (amount) => Text(
                            'Expenses today ${pesos(amount)}',
                            style: PosStyle.body.copyWith(
                              color: const Color(0xFFE5E7EB),
                            ),
                          ),
                          orElse: () => const SizedBox.shrink(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: PosStyle.gap),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: PosStyle.blue,
                  foregroundColor: PosStyle.white,
                  minimumSize: const Size.fromHeight(PosStyle.target),
                ),
                onPressed: () => context.go('/cashier'),
                icon: const Icon(Icons.add_shopping_cart_outlined),
                label: const Text('New sale'),
              ),
            ),
            const SizedBox(width: PosStyle.gap),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: PosStyle.white,
                  foregroundColor: PosStyle.ink,
                  minimumSize: const Size.fromHeight(PosStyle.target),
                ),
                onPressed: () => context.push('/expenses'),
                icon: const Icon(Icons.add),
                label: const Text('Add expense'),
              ),
            ),
          ],
        ),
        const SizedBox(height: PosStyle.gap),
        _Section('Low Stock', onMore: () => showLowStockAlerts(context)),
        products.when(
          skipLoadingOnRefresh: false,
          loading: PosSkeleton.new,
          error: (_, _) => PosState(
            'Could not load inventory.',
            Icons.error_outline,
            onRetry: () => ref.invalidate(inventoryProductsProvider),
          ),
          data: (items) {
            final low = items.where((item) => item.isLow).take(3).toList();
            if (low.isEmpty) {
              return const PosState(
                'No low-stock items.',
                Icons.inventory_2_outlined,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
        const SizedBox(height: PosStyle.gap),
        _Section('Recent Sales', onMore: () => context.go('/sales')),
        recent.when(
          loading: PosSkeleton.new,
          error: (_, _) => PosState(
            'Could not load recent sales.',
            Icons.error_outline,
            onRetry: () {
              if (admin) {
                ref.invalidate(adminRecent);
              } else {
                ref.invalidate(cashierRecent);
              }
            },
          ),
          data: (receipts) => receipts.isEmpty
              ? const PosState('No sales yet.', Icons.receipt_long_outlined)
              : Column(
                  children: [
                    for (final sale in receipts.take(4))
                      Padding(
                        padding: const EdgeInsets.only(bottom: PosStyle.small),
                        child: SaleCard(sale: sale),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

Future<void> showLowStockAlerts(BuildContext context) async {
  final pageContext = context;
  final destination = await showPosSheet<String>(
    context: context,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final products = ref.watch(inventoryProductsProvider);
        final shop = ref.watch(shopNameProvider).asData?.value;
        final admin = ref.watch(sessionProvider)?.isAdmin == true;
        final low =
            products.asData?.value.where((item) => item.isLow).toList() ??
            const <Product>[];
        void open(String path) => Navigator.pop(context, path);

        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: PosStyle.page,
            children: [
              if (shop != null) Text(shop),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Low stock alerts (${low.length})',
                      style: PosStyle.section,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close alerts',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: PosStyle.gap),
              products.when(
                skipLoadingOnRefresh: false,
                loading: PosSkeleton.new,
                error: (_, _) => PosState(
                  'Could not load alerts.',
                  Icons.error_outline,
                  onRetry: () => ref.invalidate(inventoryProductsProvider),
                ),
                data: (_) => low.isNotEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in low)
                            _LowStockCard(
                              item,
                              onOpen: () =>
                                  open('/inventory/product/${item.id}'),
                              onRestock: admin
                                  ? () => openQuickAddStock(context, ref, item)
                                  : null,
                            ),
                        ],
                      )
                    : const PosState(
                        'No low-stock items.',
                        Icons.notifications_none_outlined,
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );
  if (destination != null && pageContext.mounted) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pageContext.mounted) pageContext.push(destination);
    });
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.onMore});
  final String title;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: PosStyle.section)),
      TextButton(
        onPressed: onMore,
        child: const Text('MORE ›', style: PosStyle.chipText),
      ),
    ],
  );
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard(this.item, {this.onOpen, this.onRestock});
  final Product item;
  final VoidCallback? onOpen;
  final VoidCallback? onRestock;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: PosStyle.small),
    child: Opacity(
      opacity: item.stock == 0 ? 0.55 : 1,
      child: PosSurface(
        child: InkWell(
          borderRadius: PosStyle.cardRadius,
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: PosStyle.cardTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${item.category} • ${item.barcode}',
                style: PosStyle.subtitle,
              ),
              const SizedBox(height: PosStyle.small),
              Wrap(
                spacing: PosStyle.small,
                runSpacing: PosStyle.small,
                children: [
                  if (item.stock == 0)
                    const PosChip(
                      'Out of stock',
                      tone: PosTone.error,
                      uppercase: false,
                    )
                  else
                    PosChip(
                      '${item.stock} in stock · LOW',
                      icon: Icons.warning_amber_outlined,
                      tone: PosTone.low,
                      uppercase: false,
                    ),
                  PosChip('Min ${item.lowStockLevel}', uppercase: false),
                ],
              ),
              if (onRestock != null)
                TextButton.icon(
                  onPressed: onRestock,
                  icon: const Icon(Icons.add_box_outlined),
                  label: const Text('Add stock'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
