import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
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
            ? 2
            : 4 + (visible.isEmpty ? 1 : visible.length),
        itemBuilder: (context, index) {
          if (ranked.isEmpty) {
            return index == 0
                ? const Padding(
                    padding: AppSpace.page,
                    child: AppSectionHeader(title: 'Items sold'),
                  )
                : _empty(
                    message: 'No items sold in this period.',
                    icon: Icons.inventory_2_outlined,
                    action: 'Change period',
                    onAction: widget.onPickPeriod,
                  );
          }
          if (index == 0) return _topFive(ranked);
          if (index == 1) return _searchField();
          if (index == 2) return _sortMenu();
          if (index == 3) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.xs,
                AppSpace.lg,
                AppSpace.sm,
              ),
              child: AppSectionHeader(title: 'Items sold'),
            );
          }
          if (visible.isEmpty) {
            return _empty(
              message: 'No items match this search.',
              icon: Icons.search_off_outlined,
              action: 'Clear search',
              onAction: () {
                _controller.clear();
                _query.value = '';
              },
            );
          }
          return _itemCard(visible[index - 4]);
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

  Widget _topFive(List<SoldItem> ranked) => Padding(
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
          const AppSectionHeader(title: 'Top 5 best sellers'),
          const SizedBox(height: AppSpace.md),
          for (final (index, item) in ranked.take(5).indexed) ...[
            Row(
              children: [
                Expanded(
                  child: Text(item.name, style: AppType.row, maxLines: 1),
                ),
                Text(posCount(item.quantity, 'unit'), style: AppType.secondary),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            LinearProgressIndicator(
              value: item.quantity / ranked.first.quantity,
              minHeight: AppSpace.sm,
              borderRadius: AppSpace.pill,
              semanticsLabel:
                  '${item.name}: ${posCount(item.quantity, 'unit')}',
            ),
            if (index < 4 && index < ranked.length - 1)
              const SizedBox(height: AppSpace.md),
          ],
        ],
      ),
    ),
  );

  Widget _searchField() => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      0,
      AppSpace.lg,
      AppSpace.sm,
    ),
    child: AppSearchField(
      label: 'Search by name or barcode',
      hint: 'Product name or barcode',
      controller: _controller,
      onChanged: (value) => _query.value = value.trim().toLowerCase(),
    ),
  );

  Widget _sortMenu() => Align(
    alignment: Alignment.centerRight,
    child: PopupMenuButton<_ItemSort>(
      tooltip: 'Sort items',
      onSelected: (value) => setState(() => _sort = value),
      itemBuilder: (_) => [
        for (final option in _ItemSort.values)
          PopupMenuItem(value: option, child: Text(_sortLabel(option))),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_outlined),
            const SizedBox(width: AppSpace.xs),
            Text(_sortLabel(_sort)),
          ],
        ),
      ),
    ),
  );

  String _sortLabel(_ItemSort value) => switch (value) {
    _ItemSort.quantity => 'Most sold',
    _ItemSort.amount => 'Highest sales',
    _ItemSort.profit => 'Highest profit',
    _ItemSort.name => 'A to Z',
  };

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
          padding: AppSpace.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(item.name, style: AppType.row)),
                  AppBadge(
                    label: posCount(item.quantity, 'unit'),
                    foreground: AppColors.info,
                    background: AppColors.background,
                  ),
                ],
              ),
              if (item.barcode?.isNotEmpty == true) ...[
                const SizedBox(height: AppSpace.xs),
                Text('Barcode ${item.barcode}', style: AppType.secondary),
              ],
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sales', style: AppType.secondary),
                        MoneyText(item.amount),
                      ],
                    ),
                  ),
                  if (item.profit case final profit?)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Est. profit', style: AppType.secondary),
                          MoneyText(profit),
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
    final receiptId = await AppSheet.show<int>(
      context,
      title: 'Item transactions',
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
                    '${sale.cashier} · ${posCount(sale.quantity, 'unit')}',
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
