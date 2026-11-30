import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/data/authentication.dart';
import '../../inventory/domain/product.dart';
import '../data/sales_repository.dart';
import '../domain/sales_report.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  SalesPeriod _period = SalesPeriod.daily;
  bool _exporting = false;

  Future<void> _export() async {
    final period = _period;
    setState(() => _exporting = true);
    try {
      final bytes = await ref.read(salesRepositoryProvider).exportExcel(period);
      if (!mounted) return;
      final destination = await FilePicker.saveFile(
        fileName: 'sales-${period.name}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Save sales report',
      );
      if (mounted && destination != null) _message('Sales report saved.');
    } on SalesException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Could not export the sales report.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(salesReportProvider(_period));
    final isAdmin = ref.watch(sessionProvider)?.isAdmin == true;
    final theme = Theme.of(context);
    return DefaultTabController(
      length: SalesPeriod.values.length,
      child: Column(
        children: [
          TabBar(
            onTap: (index) =>
                setState(() => _period = SalesPeriod.values[index]),
            tabs: [
              for (final period in SalesPeriod.values) Tab(text: period.label),
            ],
          ),
          Expanded(
            child: report.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: FilledButton.tonal(
                  onPressed: () => ref.invalidate(salesReportProvider(_period)),
                  child: const Text('Could not load sales. Retry'),
                ),
              ),
              data: (data) => RefreshIndicator(
                onRefresh: () async =>
                    ref.refresh(salesReportProvider(_period).future),
                child: ListView.builder(
                  key: ValueKey(_period),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: 1 + data.transactions.length,
                  itemBuilder: (context, index) {
                    if (index > 0) {
                      final sale = data.transactions[index - 1];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text('Receipt #${sale.id}'),
                        subtitle: Text(
                          '${saleDateTime(context, sale.createdAt)}\n${sale.cashier}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(pesos(sale.total)),
                            if (sale.reversal case final reversal?)
                              Text(reversal.label),
                          ],
                        ),
                        onTap: () => context.push('/sales/${sale.id}'),
                      );
                    }
                    final chartLabel = switch (_period) {
                      SalesPeriod.daily => 'Last 7 days',
                      SalesPeriod.weekly => 'Last 7 weeks',
                      SalesPeriod.monthly ||
                      SalesPeriod.total => 'Last 7 months',
                    };
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pesos(data.total),
                          style: theme.textTheme.headlineMedium,
                        ),
                        Text('${data.count} completed transactions'),
                        if (isAdmin)
                          OutlinedButton.icon(
                            onPressed: _exporting ? null : _export,
                            icon: const Icon(Icons.file_download_outlined),
                            label: Text(
                              _exporting ? 'Exporting...' : 'Export Excel',
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text(chartLabel, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 12),
                        _SalesChart(report: data),
                        const Divider(height: 32),
                        Text('Transactions', style: theme.textTheme.titleLarge),
                        if (data.transactions.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('No transactions in this period.'),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.report});

  final SalesReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final peak = report.buckets.fold<int>(
      0,
      (max, bucket) => bucket.total > max ? bucket.total : max,
    );
    final monthly =
        report.period == SalesPeriod.monthly ||
        report.period == SalesPeriod.total;
    String label(int index) {
      final start = report.buckets[index].start;
      if (monthly) return '${start.month}/${start.year % 100}';
      return localizations.formatShortMonthDay(start);
    }

    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          maxY: peak == 0 ? 1 : peak * 1.15,
          minY: 0,
          gridData: const FlGridData(drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= report.buckets.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      label(index),
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 9),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItem: (group, _, rod, _) {
                final bucket = report.buckets[group.x];
                return BarTooltipItem(
                  '${label(group.x)}\n${pesos(bucket.total)}',
                  const TextStyle(color: Colors.white),
                );
              },
            ),
          ),
          barGroups: [
            for (final (index, bucket) in report.buckets.indexed)
              BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: bucket.total.toDouble(),
                    width: 18,
                    color: theme.colorScheme.primary,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String saleDateTime(BuildContext context, DateTime date) {
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatCompactDate(date)} '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
}
