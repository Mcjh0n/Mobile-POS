import 'dart:async';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/domain/product.dart';
import '../data/sales_repository.dart';
import '../domain/sales_range.dart';
import '../domain/sales_report.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
String _monthDay(DateTime date) => '${_months[date.month - 1]} ${date.day}';
String _date(DateTime date) => '${_monthDay(date)}, ${date.year}';

String saleDateTime(BuildContext context, DateTime date) {
  final time = MaterialLocalizations.of(context)
      .formatTimeOfDay(TimeOfDay.fromDateTime(date));
  return '${_date(date)} · $time';
}

enum _Quick {
  today('Today'),
  yesterday('Yesterday'),
  week('Last 7 days'),
  month('This month'),
  all('All time'),
  custom('Pick date');

  const _Quick(this.label);
  final String label;
}

enum _Sort {
  quantity('Most sold'),
  amount('Highest sales'),
  name('A-Z');

  const _Sort(this.label);
  final String label;
}

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});
  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final ScrollController _dateFilterController = ScrollController();
  late final Map<_Quick, GlobalKey> _dateChipKeys = {
    for (final quick in _Quick.values) quick: GlobalKey(),
  };
  late SalesRange _range;
  _Quick _quick = _Quick.today;
  _Sort _sort = _Sort.quantity;
  bool _items = false;
  bool _exporting = false;
  String _search = '';
  DateTime? _highlight;

  @override
  void initState() {
    super.initState();
    final today = localDay(DateTime.now());
    _range = SalesRange(today, today);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollSelectedDateIntoView();
    });
  }

  @override
  void dispose() {
    _dateFilterController.dispose();
    super.dispose();
  }

  void _scrollSelectedDateIntoView() {
    final context = _dateChipKeys[_quick]?.currentContext;
    if (context != null) {
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignment: .5,
          duration: PosStyle.transition,
          curve: Curves.easeOut,
        ),
      );
    }
  }

  Future<void> _select(_Quick quick) async {
    final now = localDay(DateTime.now());
    if (quick == _Quick.custom) {
      final single = await showPosSheet<bool>(
        context: context,
        builder: (context) => ListView(
          shrinkWrap: true,
          padding: PosStyle.page,
          children: [
            ListTile(
              leading: const Icon(Icons.event_outlined),
              minTileHeight: PosStyle.center,
              title: const Text('One date'),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.date_range_outlined),
              minTileHeight: PosStyle.center,
              title: const Text('Date range'),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      );
      if (single == null || !mounted) return;
      final earliest = DateTime(1970);
      if (single) {
        final date = await showDatePicker(
          context: context,
          useRootNavigator: true,
          firstDate: earliest,
          lastDate: now,
          initialDate: _range.end,
        );
        if (date != null && mounted) _update(quick, SalesRange(date, date));
      } else {
        final dates = await showDateRangePicker(
          context: context,
          useRootNavigator: true,
          firstDate: earliest,
          lastDate: now,
          initialDateRange: DateTimeRange(
            start: _range.start ?? _range.end,
            end: _range.end,
          ),
        );
        if (dates != null && mounted) {
          _update(quick, SalesRange(dates.start, dates.end));
        }
      }
      return;
    }
    final start = switch (quick) {
      _Quick.today => now,
      _Quick.yesterday => nextDay(now, -1),
      _Quick.week => nextDay(now, -6),
      _Quick.month => DateTime(now.year, now.month),
      _ => null,
    };
    _update(quick, SalesRange(start, quick == _Quick.yesterday ? start! : now));
  }

  void _update(_Quick quick, SalesRange range) {
    setState(() {
      _quick = quick;
      _range = range;
      _highlight = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollSelectedDateIntoView();
    });
  }

  Future<void> _export(RangeSalesReport report) async {
    setState(() => _exporting = true);
    final items = _items;
    try {
      final bytes = await ref
          .read(salesRepositoryProvider)
          .exportRange(report.range, items: items);
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        fileName: '${items ? 'items-sold' : 'sales'}_${report.filePeriod}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Save sales report',
      );
      if (mounted && path != null) _message('Sales report saved.');
    } on SalesException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Could not export the sales report.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final provider = rangeSalesProvider(_range);
    final report = ref.watch(provider);
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final start = _range.start ?? report.asData?.value.start;
    final end = _range.end;
    final period = start == null
        ? 'All time through ${_date(end)}'
        : start == end
        ? _date(end)
        : '${start.year == end.year ? _monthDay(start) : _date(start)} - ${_date(end)}';
    final data = report.asData?.value;
    return RefreshIndicator(
      onRefresh: () async => ref.refresh(provider.future),
      child: CustomScrollView(
        key: const ValueKey('sales-scroll-view'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _SalesFilterHeader(child: _filters(period, admin, data)),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              PosStyle.inset,
              PosStyle.inset,
              PosStyle.inset,
              PosStyle.center +
                  PosStyle.roomy +
                  MediaQuery.viewPaddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                report.when(
                  skipLoadingOnRefresh: false,
                  loading: () => [const PosSkeleton()],
                  error: (_, _) => [
                    PosState(
                      'Could not load sales.',
                      Icons.error_outline,
                      onRetry: () => ref.invalidate(provider),
                    ),
                  ],
                  data: (data) => [
                    PosSurface(
                      hero: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_items ? 'Items sold' : 'Net sales'),
                          Text(pesos(data.total), style: PosStyle.heroTotal),
                          Text(
                            _items
                                ? '${posCount(data.quantity, 'unit')} · ${posCount(data.items.length, 'product')}'
                                : posCount(data.count, 'completed transaction'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: PosStyle.roomy),
                    ...(_items ? _itemsView(data, admin) : _transactions(data)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(
    String period,
    bool admin,
    RangeSalesReport? data,
  ) => SizedBox(
    key: const ValueKey('sales-filter-header'),
    height: 152,
    child: ColoredBox(
      color: PosStyle.background,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PosStyle.inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: PosStyle.target,
              child: SegmentedButton<bool>(
                key: const ValueKey('sales-view-segmented-control'),
                segments: const [
                  ButtonSegment(value: false, label: Text('Transactions')),
                  ButtonSegment(value: true, label: Text('Items Sold')),
                ],
                selected: {_items},
                onSelectionChanged: (selection) =>
                    setState(() => _items = selection.single),
                showSelectedIcon: false,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, PosStyle.target),
                  padding: const EdgeInsets.symmetric(horizontal: PosStyle.gap),
                ),
              ),
            ),
            const SizedBox(height: PosStyle.ring),
            SizedBox(
              height: PosStyle.target,
              child: Stack(
                children: [
                  ListView.separated(
                    key: const ValueKey('sales-date-filter-scroll'),
                    controller: _dateFilterController,
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.zero,
                    itemCount: _Quick.values.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: PosStyle.small),
                    itemBuilder: (context, index) {
                      final quick = _Quick.values[index];
                      final selected = quick == _quick;
                      return SizedBox(
                        key: _dateChipKeys[quick],
                        height: PosStyle.target,
                        child: OutlinedButton(
                          onPressed: () => _select(quick),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, PosStyle.target),
                            padding: const EdgeInsets.symmetric(
                              horizontal: PosStyle.inset,
                            ),
                            backgroundColor: selected
                                ? PosStyle.blue
                                : PosStyle.white,
                            foregroundColor: selected
                                ? PosStyle.white
                                : PosStyle.filterInk,
                            side: BorderSide(
                              color: selected ? PosStyle.blue : PosStyle.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (selected)
                                const Icon(Icons.check, size: 18)
                              else if (quick == _Quick.custom)
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                ),
                              if (selected || quick == _Quick.custom)
                                const SizedBox(width: PosStyle.small),
                              Text(quick.label, maxLines: 1, softWrap: false),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: SizedBox(
                        width: 28,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                PosStyle.background.withValues(alpha: 0),
                                PosStyle.background,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PosStyle.ring),
            SizedBox(
              height: PosStyle.target,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      period,
                      key: const ValueKey('sales-selected-period'),
                      style: PosStyle.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                    ),
                  ),
                  if (admin) ...[
                    const SizedBox(width: PosStyle.small),
                    OutlinedButton.icon(
                      key: const ValueKey('sales-export-button'),
                      onPressed: data == null || _exporting
                          ? null
                          : () => _export(data),
                      icon: const Icon(Icons.file_download_outlined),
                      label: Text(_exporting ? 'Exporting…' : 'Export Excel'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, PosStyle.target),
                        padding: const EdgeInsets.symmetric(
                          horizontal: PosStyle.small,
                        ),
                        textStyle: PosStyle.chipText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _transactions(RangeSalesReport data) => [
    PosSurface(
      child: _RangeChart(
        buckets: data.buckets,
        selected: _highlight ?? data.buckets.last.start,
        onSelect: (date) => setState(() => _highlight = date),
      ),
    ),
    const SizedBox(height: PosStyle.roomy),
    const Text('Transactions', style: PosStyle.section),
    const SizedBox(height: PosStyle.gap),
    if (data.transactions.isEmpty)
      const PosState(
        'No transactions in this period.',
        Icons.receipt_long_outlined,
      ),
    for (final sale in data.transactions)
      Padding(
        padding: const EdgeInsets.only(bottom: PosStyle.gap),
        child: SaleCard(sale: sale),
      ),
  ];

  List<Widget> _itemsView(RangeSalesReport data, bool admin) {
    final best = [...data.items]
      ..sort((a, b) {
        final qty = b.quantity.compareTo(a.quantity);
        return qty == 0 ? a.name.compareTo(b.name) : qty;
      });
    if (best.isEmpty) {
      return [
        const PosState(
          'No items sold in this period',
          Icons.inventory_2_outlined,
        ),
      ];
    }
    final visible = best
        .where(
          (item) =>
              item.name.toLowerCase().contains(_search) ||
              (item.barcode?.toLowerCase().contains(_search) ?? false),
        )
        .toList();
    switch (_sort) {
      case _Sort.quantity:
        break;
      case _Sort.amount:
        visible.sort((a, b) => b.amount.compareTo(a.amount));
      case _Sort.name:
        visible.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    }
    return [
      PosSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top 5 best sellers', style: PosStyle.cardTitle),
            for (final item in best.take(5))
              Padding(
                padding: const EdgeInsets.only(top: PosStyle.gap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${item.name} · ${item.quantity}'),
                    LinearProgressIndicator(
                      value: item.quantity / best.first.quantity,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: PosStyle.roomy),
      TextFormField(
        initialValue: _search,
        decoration: const InputDecoration(
          labelText: 'Search by name or barcode',
          prefixIcon: Icon(Icons.search_outlined),
        ),
        onChanged: (value) =>
            setState(() => _search = value.trim().toLowerCase()),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: PopupMenuButton<_Sort>(
          tooltip: 'Sort items',
          onSelected: (sort) => setState(() => _sort = sort),
          itemBuilder: (_) => [
            for (final sort in _Sort.values)
              PopupMenuItem(value: sort, child: Text(sort.label)),
          ],
          child: Padding(padding: PosStyle.page, child: Text(_sort.label)),
        ),
      ),
      if (visible.isEmpty)
        const PosState('No results', Icons.search_off_outlined),
      for (final item in visible)
        Padding(
          padding: const EdgeInsets.only(bottom: PosStyle.gap),
          child: Card(
            child: ListTile(
              contentPadding: PosStyle.page,
              title: Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.barcode case final code?) Text(code),
                  Wrap(
                    spacing: PosStyle.inset,
                    runSpacing: PosStyle.small,
                    children: [
                      Text(posCount(item.quantity, 'unit')),
                      PosLabeledMoney('Sales ', pesos(item.amount)),
                      if (admin) ...[
                        if (item.cost case final cost?)
                          PosLabeledMoney('Est. cost ', pesos(cost))
                        else
                          const Text('Cost —'),
                        if (item.profit case final profit?)
                          PosLabeledMoney('Est. profit ', pesos(profit))
                        else
                          const Text('Profit —'),
                      ],
                    ],
                  ),
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _details(item),
            ),
          ),
        ),
    ];
  }

  void _details(SoldItem item) => showPosSheet<void>(
    context: context,
    builder: (context) => ListView(
      shrinkWrap: true,
      padding: PosStyle.page,
      children: [
        Text(item.name, style: PosStyle.section),
        for (final sale in item.sales)
          ListTile(
            title: Text(saleDateTime(context, sale.date)),
            subtitle: PosLabeledMoney(
              '${sale.cashier} · ${posCount(sale.quantity, 'unit')} · ',
              pesos(sale.amount),
            ),
            onTap: () {
              Navigator.pop(context);
              this.context.push('/sales/${sale.receiptId}');
            },
          ),
      ],
    ),
  );
}

class _SalesFilterHeader extends SliverPersistentHeaderDelegate {
  const _SalesFilterHeader({required this.child});

  final Widget child;

  @override
  double get minExtent => 152;

  @override
  double get maxExtent => 152;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(_SalesFilterHeader oldDelegate) =>
      child != oldDelegate.child;
}

int _axisStep(int peakCentavos) {
  final target = math.max(1, (peakCentavos / 400).ceil());
  var magnitude = 1;
  while (magnitude * 10 < target) {
    magnitude *= 10;
  }
  return [
    1,
    2,
    5,
    10,
  ].map((step) => step * magnitude).firstWhere((step) => step >= target);
}

String _wholePesos(int amount) =>
    'P${amount.toString().replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (digit) => '${digit[0]},')}';

class _RangeChart extends StatelessWidget {
  const _RangeChart({
    required this.buckets,
    required this.selected,
    required this.onSelect,
  });
  final List<SalesBucket> buckets;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  double _labelWidth(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final step = _axisStep(
      buckets.fold<int>(0, (peak, bucket) => math.max(peak, bucket.total)),
    );
    const divisions = 4;
    const plotHeight = 148.0;
    final ceiling = step * divisions * 100.0;
    final textScaler = MediaQuery.textScalerOf(context);
    final labelStyle = PosStyle.chartLabel;
    final labelHeight =
        textScaler.scale(labelStyle.fontSize!) * labelStyle.height! +
        PosStyle.ring;
    final ticks = [
      for (var tick = divisions; tick >= 0; tick--) _wholePesos(step * tick),
    ];
    final tickWidths = [
      for (final tick in ticks) _labelWidth(context, tick, labelStyle),
    ];
    final axisWidth = math.min(
      104.0,
      tickWidths.reduce(math.max) + PosStyle.small,
    );
    final daily =
        buckets.length == 1 || buckets[1].start == nextDay(buckets.first.start);
    final weekly =
        !daily && buckets[1].start == nextDay(buckets.first.start, 7);
    final labelStride = (buckets.length / 12).ceil();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: axisWidth,
          height: plotHeight + 2 * labelHeight,
          child: Stack(
            children: [
              for (var tick = 0; tick <= divisions; tick++)
                if (tickWidths[tick] <= axisWidth - PosStyle.small)
                  Positioned(
                    top: labelHeight / 2 + tick * plotHeight / divisions,
                    left: 0,
                    right: PosStyle.small,
                    height: labelHeight,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(ticks[tick], style: labelStyle, maxLines: 1),
                    ),
                  ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scrolls = buckets.length > 7;
              final cellWidth = scrolls
                  ? math.max(72.0, textScaler.scale(68))
                  : constraints.maxWidth / buckets.length;
              final plot = Row(
                children: [
                  for (final (index, bucket) in buckets.indexed)
                    SizedBox(
                      width: cellWidth,
                      child: _bar(
                        context,
                        bucket: bucket,
                        width: cellWidth,
                        plotHeight: plotHeight,
                        labelHeight: labelHeight,
                        ceiling: ceiling,
                        divisions: divisions,
                        label:
                            index % labelStride == 0 ||
                                bucket.start == selected ||
                                index == buckets.length - 1
                            ? daily
                                  ? '${bucket.start.day}'
                                  : weekly
                                  ? '${bucket.start.month}/${bucket.start.day}'
                                  : _months[bucket.start.month - 1]
                            : '',
                      ),
                    ),
                ],
              );
              return scrolls
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: plot,
                    )
                  : plot;
            },
          ),
        ),
      ],
    );
  }

  Widget _bar(
    BuildContext context, {
    required SalesBucket bucket,
    required double width,
    required double plotHeight,
    required double labelHeight,
    required double ceiling,
    required int divisions,
    required String label,
  }) {
    final active = bucket.start == selected;
    final color = active ? PosStyle.navy : PosStyle.blue;
    final amount = pesos(bucket.total);
    final showAmount =
        bucket.total > 0 &&
        _labelWidth(context, amount, PosStyle.chartMoney) <=
            width - PosStyle.ring;
    final showLabel =
        label.isNotEmpty &&
        _labelWidth(context, label, PosStyle.chartLabel) <=
            width - PosStyle.ring;
    final height = bucket.total == 0
        ? PosStyle.ring
        : bucket.total / ceiling * plotHeight;
    void select() => onSelect(bucket.start);
    return Semantics(
      label: '${_date(bucket.start)}, $amount',
      button: true,
      selected: active,
      onTap: select,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: select,
          child: SizedBox(
            height: plotHeight + labelHeight * 2,
            child: Stack(
              children: [
                for (var tick = 0; tick <= divisions; tick++)
                  Positioned(
                    top: labelHeight + tick * plotHeight / divisions,
                    left: 0,
                    right: 0,
                    child: const ColoredBox(
                      color: PosStyle.border,
                      child: SizedBox(height: 1),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: labelHeight,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showAmount)
                        Text(amount, style: PosStyle.chartMoney, maxLines: 1),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(PosStyle.ring),
                        ),
                        child: SizedBox(
                          width: bucket.total == 0 ? PosStyle.small : 18,
                          height: height,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showLabel)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: labelHeight,
                    child: Center(
                      child: Text(
                        label,
                        style: PosStyle.chartLabel,
                        maxLines: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SaleCard extends StatelessWidget {
  const SaleCard({super.key, required this.sale});
  final SaleTransaction sale;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      shape: const RoundedRectangleBorder(borderRadius: PosStyle.cardRadius),
      contentPadding: const EdgeInsets.fromLTRB(
        PosStyle.gap,
        PosStyle.small,
        PosStyle.inset,
        PosStyle.small,
      ),
      leading: const Icon(Icons.receipt_long_outlined, color: PosStyle.blue),
      title: Text('Receipt #${sale.id}', style: PosStyle.cardTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${saleDateTime(context, sale.createdAt)} • ${sale.cashier}'),
          const SizedBox(height: PosStyle.small),
          Wrap(
            spacing: PosStyle.small,
            runSpacing: PosStyle.small,
            children: [
              PosChip(pesos(sale.total), isMoney: true),
              PosChip(posCount(sale.quantity, 'item')),
              PosChip(
                sale.reversal?.label ?? 'Paid',
                tone: sale.reversal == null ? PosTone.success : PosTone.error,
                icon: sale.reversal == null
                    ? Icons.check_circle_outline
                    : Icons.remove_circle_outline,
              ),
            ],
          ),
        ],
      ),
      onTap: () => context.push('/sales/${sale.id}'),
    ),
  );
}
