import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/utils/money_format.dart';
import '../domain/sales_range.dart';
import 'sales_transaction_card.dart';

enum _ItemSort { quantity, amount, profit, name }

class AdminItemsSoldList extends ConsumerStatefulWidget {
  const AdminItemsSoldList({
    super.key,
    required this.data,
    required this.onPickPeriod,
  });

  final RangeSalesReport data;
  final VoidCallback onPickPeriod;

  @override
  ConsumerState<AdminItemsSoldList> createState() => _AdminItemsSoldListState();
}

class _AdminItemsSoldListState extends ConsumerState<AdminItemsSoldList> {
  final _controller = TextEditingController();
  final _query = ValueNotifier<String>('');
  _ItemSort _sort = _ItemSort.quantity;

  @override
  void dispose() {
    _controller.dispose();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: _query,
    builder: (context, query, _) {
      final l10n = appText(context);
      final ranked = [...widget.data.items]
        ..sort((a, b) {
          final count = b.quantity.compareTo(a.quantity);
          return count == 0
              ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
              : count;
        });
      final visible = ranked
          .where(
            (item) =>
                item.name.toLowerCase().contains(query) ||
                (item.barcode?.toLowerCase().contains(query) ?? false),
          )
          .toList();
      _sortItems(visible);
      return SliverList.builder(
        itemCount: ranked.isEmpty
            ? 1
            : 2 + (visible.isEmpty ? 1 : visible.length),
        itemBuilder: (context, index) {
          if (ranked.isEmpty) {
            return _empty(
              message: l10n.salesNoItemsInPeriod,
              icon: Icons.inventory_2_outlined,
              action: l10n.salesChangePeriod,
              onAction: widget.onPickPeriod,
            );
          }
          if (index == 0) return _topFive(context, ranked);
          if (index == 1) return _searchField(context);
          if (visible.isEmpty) {
            return _empty(
              message: l10n.salesNoItemsMatch,
              icon: Icons.search_off_outlined,
              action: l10n.salesClearSearch,
              onAction: () {
                _controller.clear();
                _query.value = '';
              },
            );
          }
          return _itemCard(visible[index - 2]);
        },
      );
    },
  );

  void _sortItems(List<SoldItem> items) {
    switch (_sort) {
      case _ItemSort.quantity:
        break;
      case _ItemSort.amount:
        items.sort((a, b) => b.amount.compareTo(a.amount));
      case _ItemSort.profit:
        items.sort(
          (a, b) =>
              (b.profit ?? -0x7fffffff).compareTo(a.profit ?? -0x7fffffff),
        );
      case _ItemSort.name:
        items.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    }
  }

  Widget _topFive(BuildContext context, List<SoldItem> ranked) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      AppSpace.lg,
      AppSpace.lg,
      AppSpace.md,
    ),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(title: appText(context).salesTopFive),
          const SizedBox(height: AppSpace.md),
          for (final (index, item) in ranked.take(5).indexed) ...[
            Row(
              children: [
                Expanded(
                  child: Text(item.name, style: AppType.row, maxLines: 1),
                ),
                Text(
                  appText(context).salesUnitCount(item.quantity),
                  style: AppType.secondary,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            LinearProgressIndicator(
              value: item.quantity / ranked.first.quantity,
              minHeight: AppSpace.sm,
              borderRadius: AppSpace.pill,
              semanticsLabel:
                  '${item.name}: ${appText(context).salesUnitCount(item.quantity)}',
            ),
            if (index < 4 && index < ranked.length - 1)
              const SizedBox(height: AppSpace.md),
          ],
        ],
      ),
    ),
  );

  Widget _searchField(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      0,
      AppSpace.lg,
      AppSpace.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchField(
          label: appText(context).salesSearchByNameOrBarcode,
          hint: appText(context).salesProductNameOrBarcode,
          controller: _controller,
          onChanged: (value) => _query.value = value.trim().toLowerCase(),
          showLabel: false,
        ),
        Align(alignment: Alignment.centerRight, child: _sortMenu(context)),
      ],
    ),
  );

  Widget _sortMenu(BuildContext context) => PopupMenuButton<_ItemSort>(
    tooltip: appText(context).salesSortItems,
    onSelected: (value) => setState(() => _sort = value),
    itemBuilder: (_) => [
      for (final option in _ItemSort.values)
        PopupMenuItem(value: option, child: Text(_sortLabel(context, option))),
    ],
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpace.target,
        minHeight: AppSpace.target,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_outlined),
            const SizedBox(width: AppSpace.xs),
            Text(
              _sortLabel(context, _sort),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    ),
  );

  String _sortLabel(BuildContext context, _ItemSort value) {
    final l10n = appText(context);
    return switch (value) {
      _ItemSort.quantity => l10n.salesMostSold,
      _ItemSort.amount => l10n.salesHighestSales,
      _ItemSort.profit => l10n.salesHighestProfit,
      _ItemSort.name => l10n.salesAlphabetical,
    };
  }

  Widget _itemCard(SoldItem item) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      0,
      AppSpace.lg,
      AppSpace.md,
    ),
    child: AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('sales-item-${item.barcode ?? item.name}'),
        borderRadius: AppSpace.card,
        onTap: () => _showItemTransactions(item),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: AppType.row,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AppBadge(
                    label: appText(context).countUnits(item.quantity),
                    foreground: AppColors.info,
                    background: AppColors.background,
                  ),
                ],
              ),
              if (item.barcode?.isNotEmpty == true) ...[
                const SizedBox(height: AppSpace.xs),
                Text(
                  appText(context).salesBarcodeValue(item.barcode!),
                  style: AppType.secondary,
                ),
              ],
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appText(context).salesItemSales,
                          style: AppType.secondary,
                        ),
                        _compactMoney(
                          item.amount,
                          AppColors.moneyNetSalesLight,
                        ),
                      ],
                    ),
                  ),
                  if (item.profit case final profit?)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            appText(context).salesEstimatedProfit,
                            style: AppType.secondary,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                profit < 0
                                    ? Icons.trending_down_outlined
                                    : Icons.trending_up_outlined,
                                size: 18,
                                color: profit < 0
                                    ? AppColors.moneyExpenseLight
                                    : AppColors.moneyProfitLight,
                              ),
                              const SizedBox(width: AppSpace.xs),
                              _compactMoney(
                                profit,
                                profit < 0
                                    ? AppColors.moneyExpenseLight
                                    : AppColors.moneyProfitLight,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _compactMoney(int centavos, Color color) => Text(
    pesos(centavos),
    style: AppType.money.copyWith(
      fontSize: AppType.chip.fontSize,
      color: color,
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );

  Widget _empty({
    required String message,
    required IconData icon,
    required String action,
    required VoidCallback onAction,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      AppSpace.md,
      AppSpace.lg,
      AppSpace.xl,
    ),
    child: AppCard(
      child: Column(
        children: [
          Icon(icon, size: AppSpace.icon * 2, color: AppColors.secondary),
          const SizedBox(height: AppSpace.md),
          Text(message, textAlign: TextAlign.center, style: AppType.body),
          const SizedBox(height: AppSpace.md),
          OutlinedButton(onPressed: onAction, child: Text(action)),
        ],
      ),
    ),
  );

  Future<void> _showItemTransactions(SoldItem item) async {
    final l10n = appText(context);
    final receiptId = await AppSheet.show<int>(
      context,
      title: l10n.salesItemTransactions,
      aboveDockedNavigation: true,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(item.name, style: AppType.section),
          const SizedBox(height: AppSpace.md),
          for (final sale in item.sales)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  minTileHeight: AppSpace.largeTarget,
                  title: Text(
                    saleDateTime(sheetContext, sale.date),
                    style: AppType.row,
                  ),
                  subtitle: Text(
                    '${sale.cashier} · ${l10n.salesUnitCount(sale.quantity)}',
                    style: AppType.secondary,
                  ),
                  trailing: MoneyText(sale.amount),
                  onTap: () => Navigator.pop(sheetContext, sale.receiptId),
                ),
              ),
            ),
        ],
      ),
    );
    if (receiptId != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.push('/sales/$receiptId');
      });
    }
  }
}
