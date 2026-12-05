import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/sales_report.dart';
import '../domain/sales_range.dart';
import 'admin_items_sold_list.dart';
import 'sales_overview_card.dart';
import 'sales_trend_chart.dart';
import 'sales_transaction_card.dart';

class AdminSalesReportList extends ConsumerStatefulWidget {
  const AdminSalesReportList({
    super.key,
    required this.data,
    required this.itemsView,
    required this.onPickPeriod,
  });

  final RangeSalesReport data;
  final bool itemsView;
  final VoidCallback onPickPeriod;

  @override
  ConsumerState<AdminSalesReportList> createState() =>
      _AdminSalesReportListState();
}

class _AdminSalesReportListState extends ConsumerState<AdminSalesReportList> {
  final _searchController = TextEditingController();
  final _search = ValueNotifier<String>('');
  int _chartMode = 0;
  DateTime? _highlight;

  @override
  void dispose() {
    _searchController.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemsView) {
      return AdminItemsSoldList(
        data: widget.data,
        onPickPeriod: widget.onPickPeriod,
      );
    }
    return ValueListenableBuilder<String>(
      valueListenable: _search,
      builder: (context, query, _) => _buildTransactions(query),
    );
  }

  Widget _buildTransactions(String query) {
    final l10n = appText(context);
    final needle = query.trim().replaceFirst(RegExp(r'^#'), '');
    final visible = widget.data.transactions
        .where((sale) => sale.id.toString().contains(needle))
        .toList();
    final rows = <({String? day, SaleTransaction? sale})>[];
    var previousDay = '';
    for (final sale in visible) {
      final day = MaterialLocalizations.of(context)
          .formatMediumDate(sale.createdAt);
      if (day != previousDay) {
        rows.add((day: day, sale: null));
        previousDay = day;
      }
      rows.add((day: null, sale: sale));
    }
    const leadingCount = 4;
    final empty = widget.data.transactions.isEmpty
        ? l10n.salesNoTransactionsInPeriod
        : l10n.salesNoReceiptsMatch;
    return SliverList.builder(
      itemCount: leadingCount + (rows.isEmpty ? 1 : rows.length),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: SalesOverviewCard(data: widget.data),
          );
        }
        if (index == 1) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              0,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: _trendCard(),
          );
        }
        if (index == 2) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              0,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: AppSearchField(
              label: l10n.salesReceiptNumberSearchLabel,
              hint: l10n.salesReceiptNumberSearchHint,
              controller: _searchController,
              onChanged: (value) => _search.value = value.trim().toLowerCase(),
            ),
          );
        }
        if (index == 3) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.xs,
              AppSpace.lg,
              AppSpace.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(
                l10n.salesTransactionsHeading,
                style: AppType.section,
              ),
            ),
          );
        }
        if (rows.isEmpty) {
          return _empty(empty, Icons.receipt_long_outlined);
        }
        final row = rows[index - leadingCount];
        if (row.day case final day?) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.md,
              AppSpace.lg,
              AppSpace.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(day, style: AppType.row),
            ),
          );
        }
        final sale = row.sale!;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            0,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: SaleCard(
            sale: sale,
            adminProfit: widget.data.adminProfit?.transactions[sale.id],
          ),
        );
      },
    );
  }

  Widget _trendCard() {
    final l10n = appText(context);
    final profit = widget.data.adminProfit;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(title: l10n.salesTrend),
          if (profit != null) ...[
            const SizedBox(height: AppSpace.md),
            AppSegmentedControl<int>(
              label: l10n.salesChartMetric,
              options: {
                0: l10n.salesMetricSales,
                1: l10n.salesMetricProfit,
                2: l10n.salesMetricExpenses,
              },
              value: _chartMode,
              onChanged: (value) => setState(() => _chartMode = value),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          SalesTrendChart(
            buckets: widget.data.buckets,
            profitBuckets: profit?.buckets ?? const [],
            expenseBuckets: widget.data.expenseBuckets,
            chartMode: _chartMode,
            selected:
                _highlight ??
                widget.data.buckets.lastOrNull?.start ??
                widget.data.range.end,
            onSelect: (date) => setState(() => _highlight = date),
          ),
        ],
      ),
    );
  }

  Widget _empty(String message, IconData icon) => Padding(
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
          OutlinedButton(
            onPressed: widget.data.transactions.isEmpty
                ? widget.onPickPeriod
                : () {
                    _searchController.clear();
                    _search.value = '';
                  },
            child: Text(
              widget.data.transactions.isEmpty
                  ? appText(context).salesChangePeriod
                  : appText(context).salesClearSearch,
            ),
          ),
        ],
      ),
    ),
  );
}
