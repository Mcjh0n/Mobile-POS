import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../expenses/presentation/expenses_screen.dart';
import '../../expenses/data/expense_repository.dart';
import '../../inventory/domain/product.dart';
import '../data/sales_repository.dart';
import '../domain/sales_range.dart';
import '../domain/sales_report.dart';
import 'sales_period_picker.dart';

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
  profit('Highest profit'),
  name('A-Z');

  const _Sort(this.label);
  final String label;
}

final salesItemsViewProvider = NotifierProvider<SalesItemsViewController, int>(
  SalesItemsViewController.new,
);

class SalesItemsViewController extends Notifier<int> {
  @override
  int build() => 0;

  void selectItems(int view) => state = view;
}

class SalesViewSegmentedControl extends ConsumerWidget {
  const SalesViewSegmentedControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(sessionProvider)?.isAdmin != true) {
      return const SizedBox.shrink();
    }
    final view = ref.watch(salesItemsViewProvider);
    return Container(
      key: const ValueKey('sales-view-segmented-control'),
      height: PosStyle.target,
      padding: const EdgeInsets.all(PosStyle.ring),
      decoration: const BoxDecoration(
        color: PosStyle.glass,
        borderRadius: PosStyle.pill,
      ),
      child: Row(
        children: [
          _segment(ref, 'Transactions', selected: view == 0, value: 0),
          _segment(ref, 'Items Sold', selected: view == 1, value: 1),
          _segment(ref, 'Expenses', selected: view == 2, value: 2),
        ],
      ),
    );
  }

  Widget _segment(
    WidgetRef ref,
    String label, {
    required bool selected,
    required int value,
  }) => Expanded(
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: PosStyle.pill,
          onTap: () =>
              ref.read(salesItemsViewProvider.notifier).selectItems(value),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? PosStyle.white : Colors.transparent,
              borderRadius: PosStyle.pill,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PosStyle.button.copyWith(
                color: selected ? PosStyle.blue : PosStyle.white,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});
  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  late SalesRange _range;
  _Quick _quick = _Quick.today;
  _Sort _sort = _Sort.quantity;
  int _chartMode = 0;
  bool _cashierItems = false;
  bool _cashierSortByName = false;
  String _receiptSearch = '';
  String _productSearch = '';
  SalesRange? _cashierRange;
  String _cashierPeriod = 'Today';
  bool _exporting = false;
  String _search = '';
  DateTime? _highlight;

  @override
  void initState() {
    super.initState();
    final today = localDay(DateTime.now());
    _range = SalesRange(today, today);
  }

  Future<void> _showPeriodOptions() async {
    final selection = await showSalesPeriodPicker(
      context: context,
      current: _range,
    );
    if (selection == null || !mounted) return;
    final quick = switch (selection.label) {
      'Today' => _Quick.today,
      'Yesterday' => _Quick.yesterday,
      'Last 7 days' => _Quick.week,
      'This month' => _Quick.month,
      'All time' => _Quick.all,
      _ => _Quick.custom,
    };
    _update(quick, selection.range);
  }

  void _update(_Quick quick, SalesRange range) {
    setState(() {
      _quick = quick;
      _range = range;
      _highlight = null;
    });
  }

  Future<void> _export(RangeSalesReport report) async {
    setState(() => _exporting = true);
    final items = ref.read(salesItemsViewProvider) == 1;
    try {
      final view = ref.read(salesItemsViewProvider);
      final bytes = view == 2
          ? await ref.read(expenseRepositoryProvider).export(report.range)
          : await ref
                .read(salesRepositoryProvider)
                .exportRange(report.range, items: items);
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        fileName:
            '${ref.read(salesItemsViewProvider) == 2
                ? 'expenses'
                : items
                ? 'items-sold'
                : 'sales'}_${report.filePeriod}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Save sales report',
      );
      if (mounted && path != null) {
        _message(
          ref.read(salesItemsViewProvider) == 2
              ? 'Expenses report saved.'
              : 'Sales report saved.',
        );
      }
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

  Future<void> _showProfitHelp() => showPosSheet<void>(
    context: context,
    builder: (context) => Padding(
      padding: PosStyle.page,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Estimated profit', style: PosStyle.section),
          const SizedBox(height: PosStyle.gap),
          const Text(
            'Est. profit = sum of (unit price − unit cost) × quantity, '
            'minus the full sale discount. Net sales are the amount paid '
            'after discount; margin is profit ÷ net sales. Voided and '
            'refunded sales are excluded. A partial refund reduces both '
            'sales and profit. This estimate ignores rent, salaries and '
            'other expenses. Net after expenses = estimated profit minus expenses. It is an estimate, not accounting. Inventory purchases are not expenses because their cost is counted when the items are sold.',
          ),
        ],
      ),
    ),
  );

  List<Widget> _noCostNotice(BuildContext context, int count) => count == 0
      ? const []
      : [
          PosSurface(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.info_outline, color: PosStyle.low),
                const SizedBox(width: PosStyle.small),
                Text(
                  '$count ${count == 1 ? 'item has' : 'items have'} no cost price, profit may be higher than real.',
                ),
                TextButton(
                  onPressed: () => context.go('/inventory'),
                  child: const Text('Fix in Inventory'),
                ),
              ],
            ),
          ),
          const SizedBox(height: PosStyle.gap),
        ];

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    if (!admin) return _cashierView();
    final provider = rangeSalesProvider(_range);
    final report = ref.watch(provider);
    final view = ref.watch(salesItemsViewProvider);
    if (view == 2) return ExpensesScreen(range: _range, embedded: true);
    final itemsView = view == 1;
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
              posPagePadding(context).bottom,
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
                          const Text('Net sales'),
                          Text(pesos(data.total), style: PosStyle.heroTotal),
                          Text(posCount(data.count, 'transaction')),
                          if (itemsView)
                            Text(
                              '${posCount(data.quantity, 'unit')} · ${posCount(data.items.length, 'different product')}',
                            ),
                          if (admin)
                            if (data.adminProfit case final profit?) ...[
                              const Divider(color: PosStyle.glass, height: 24),
                              Row(
                                children: [
                                  const Expanded(child: Text('Est. profit')),
                                  IconButton(
                                    tooltip:
                                        'How estimated profit is calculated',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: _showProfitHelp,
                                    icon: const Icon(Icons.info_outline),
                                    color: PosStyle.white,
                                  ),
                                  Flexible(
                                    child: Text(
                                      pesos(profit.profit),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: PosStyle.money.copyWith(
                                        color: profit.profit < 0
                                            ? PosStyle.heroLoss
                                            : PosStyle.heroProfit,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Expanded(child: Text('Margin')),
                                  Flexible(
                                    child: Text(
                                      _percent(
                                        profit.marginPercent(data.total),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                ],
                              ),
                              Consumer(
                                builder: (context, ref, _) {
                                  final start = _range.start ?? DateTime(2000);
                                  final expenses = ref.watch(
                                    expenseTotalProvider((
                                      start: start,
                                      end: _range.end,
                                    )),
                                  );
                                  return expenses.when(
                                    loading: () => const SizedBox.shrink(),
                                    error: (_, _) => const SizedBox.shrink(),
                                    data: (amount) => Column(
                                      children: [
                                        Row(
                                          children: [
                                            const Expanded(
                                              child: Text('Expenses'),
                                            ),
                                            Text(pesos(amount)),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            const Expanded(
                                              child: Text('Net after expenses'),
                                            ),
                                            Text(
                                              pesos(profit.profit - amount),
                                              style: PosStyle.money.copyWith(
                                                color:
                                                    profit.profit - amount < 0
                                                    ? PosStyle.heroLoss
                                                    : PosStyle.heroProfit,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                        ],
                      ),
                    ),
                    const SizedBox(height: PosStyle.roomy),
                    if (admin)
                      if (data.adminProfit case final profit?)
                        ..._noCostNotice(context, profit.noCostItems),
                    ...(itemsView
                        ? _itemsView(data, admin && data.adminProfit != null)
                        : _transactions(data, admin)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cashierView() {
    final today = localDay(DateTime.now());
    final range = _cashierRange ?? SalesRange(today, today);
    final data = ref.watch(cashierSalesProvider(range));
    return ListView(
      padding: posPagePadding(context),
      children: [
        Row(
          children: [
            Expanded(
              child: _cashierItems
                  ? OutlinedButton(
                      onPressed: () => setState(() => _cashierItems = false),
                      child: const Text('Transactions'),
                    )
                  : FilledButton(
                      onPressed: () {},
                      child: const Text('Transactions'),
                    ),
            ),
            const SizedBox(width: PosStyle.small),
            Expanded(
              child: !_cashierItems
                  ? OutlinedButton(
                      onPressed: () => setState(() => _cashierItems = true),
                      child: const Text('Items Sold'),
                    )
                  : FilledButton(
                      onPressed: () {},
                      child: const Text('Items Sold'),
                    ),
            ),
          ],
        ),
        const SizedBox(height: PosStyle.gap),
        OutlinedButton.icon(
          onPressed: () async {
            final selected = await showSalesPeriodPicker(
              context: context,
              current: range,
              cashier: true,
            );
            if (!mounted || selected == null) return;
            setState(() {
              _cashierPeriod = selected.label;
              _cashierRange = selected.range;
            });
          },
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(_cashierPeriod),
        ),
        const SizedBox(height: PosStyle.gap),
        TextFormField(
          key: ValueKey(_cashierItems),
          initialValue: _cashierItems ? _productSearch : _receiptSearch,
          keyboardType: _cashierItems
              ? TextInputType.text
              : TextInputType.number,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: _cashierItems
                ? 'Search name or barcode'
                : 'Search receipt number',
          ),
          onChanged: (value) => setState(() {
            if (_cashierItems) {
              _productSearch = value;
            } else {
              _receiptSearch = value;
            }
          }),
        ),
        if (_cashierItems)
          Align(
            alignment: Alignment.centerRight,
            child: PopupMenuButton<bool>(
              tooltip: 'Sort items',
              onSelected: (value) => setState(() => _cashierSortByName = value),
              itemBuilder: (_) => const [
                PopupMenuItem(value: false, child: Text('Most sold')),
                PopupMenuItem(value: true, child: Text('A-Z')),
              ],
              child: Padding(
                padding: PosStyle.page,
                child: Text(_cashierSortByName ? 'A-Z' : 'Most sold'),
              ),
            ),
          ),
        const SizedBox(height: PosStyle.gap),
        ...data.when(
          loading: () => [const PosSkeleton()],
          error: (_, _) => [
            PosState(
              'Could not load sales.',
              Icons.error_outline,
              onRetry: () => ref.invalidate(cashierSalesProvider(range)),
            ),
          ],
          data: (sales) => _cashierItems
              ? _cashierItemRows(sales.items)
              : _cashierReceiptRows(sales.transactions),
        ),
      ],
    );
  }

  List<Widget> _cashierReceiptRows(List<SaleTransaction> transactions) {
    final search = _receiptSearch.trim().replaceFirst(RegExp(r'^#'), '');
    final results = transactions.where(
      (sale) => sale.id.toString().contains(search),
    );
    return [
      if (results.isEmpty)
        const PosState('No matching receipts', Icons.receipt_long_outlined),
      for (final sale in results) SaleCard(sale: sale),
    ];
  }

  List<Widget> _cashierItemRows(List<CashierSoldItem> items) {
    final search = _productSearch.trim().toLowerCase();
    final results = items
        .where(
          (item) =>
              item.name.toLowerCase().contains(search) ||
              (item.barcode?.toLowerCase().contains(search) ?? false),
        )
        .toList();
    if (_cashierSortByName) {
      results.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    }
    return [
      if (results.isEmpty)
        const PosState('No matching items', Icons.inventory_2_outlined),
      for (final item in results)
        Card(
          child: ListTile(
            title: Text(item.name),
            subtitle: Text(item.category),
            trailing: Text(posCount(item.quantity, 'unit')),
          ),
        ),
    ];
  }

  Widget _filters(
    String period,
    bool admin,
    RangeSalesReport? data,
  ) => SizedBox(
    key: const ValueKey('sales-filter-header'),
    height: 126,
    child: ColoredBox(
      color: PosStyle.background,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PosStyle.inset,
          vertical: PosStyle.ring,
        ),
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('sales-period-button'),
                      onPressed: _showPeriodOptions,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, PosStyle.target),
                        padding: const EdgeInsets.symmetric(
                          horizontal: PosStyle.ring,
                        ),
                        backgroundColor: _periodHighlighted
                            ? PosStyle.blueTint
                            : PosStyle.white,
                        foregroundColor: PosStyle.filterInk,
                        side: BorderSide(
                          color: _periodHighlighted
                              ? PosStyle.blue
                              : PosStyle.border,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 16),
                          const SizedBox(width: PosStyle.ring),
                          Expanded(
                            child: Text(
                              _periodButtonLabel(period),
                              key: const ValueKey('sales-period-button-label'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              softWrap: false,
                              style: PosStyle.body.copyWith(
                                color: PosStyle.filterInk,
                              ),
                            ),
                          ),
                          const SizedBox(width: PosStyle.ring),
                          const Icon(Icons.keyboard_arrow_down, size: 16),
                        ],
                      ),
                    ),
                  ),
                  if (admin) ...[
                    const SizedBox(width: PosStyle.small),
                    PosIconAction(
                      key: const ValueKey('sales-export-button'),
                      label: 'Export Excel',
                      icon: Icons.file_download_outlined,
                      onPressed: data == null || _exporting
                          ? null
                          : () => _export(data),
                      size: 56,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      outlineColor: PosStyle.border,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: PosStyle.ring),
            SizedBox(
              height: 54,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  period,
                  key: const ValueKey('sales-selected-period'),
                  style: PosStyle.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  bool get _periodHighlighted =>
      _quick != _Quick.today && _quick != _Quick.yesterday;

  String _periodButtonLabel(String period) => switch (_quick) {
    _Quick.today => _Quick.today.label,
    _Quick.yesterday => _Quick.yesterday.label,
    _Quick.week => _Quick.week.label,
    _Quick.month => _Quick.month.label,
    _Quick.all => _Quick.all.label,
    _Quick.custom => period,
  };

  List<Widget> _transactions(RangeSalesReport data, bool admin) => [
    PosSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (admin && data.adminProfit != null) ...[
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Sales')),
                  ButtonSegment(value: 1, label: Text('Profit')),
                  ButtonSegment(value: 2, label: Text('Expenses')),
                ],
                selected: {_chartMode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    setState(() => _chartMode = selection.single),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, PosStyle.target),
                ),
              ),
            ),
            const SizedBox(height: PosStyle.gap),
          ],
          _RangeChart(
            buckets: data.buckets,
            profitBuckets: data.adminProfit?.buckets ?? const [],
            expenseBuckets: data.expenseBuckets,
            chartMode: _chartMode,
            selected: _highlight ?? data.buckets.last.start,
            onSelect: (date) => setState(() => _highlight = date),
          ),
        ],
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
        child: SaleCard(
          sale: sale,
          adminProfit: admin ? data.adminProfit?.transactions[sale.id] : null,
        ),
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
      case _Sort.profit:
        visible.sort(
          (a, b) =>
              (b.profit ?? -0x7fffffff).compareTo(a.profit ?? -0x7fffffff),
        );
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
            for (final sort in _Sort.values.where(
              (sort) => admin || sort != _Sort.profit,
            ))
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
                      PosLabeledMoney('Gross ', pesos(item.gross)),
                      PosLabeledMoney(
                        'Discount ',
                        pesos(item.gross - item.amount),
                      ),
                      PosLabeledMoney('Net ', pesos(item.amount)),
                      if (admin) ...[
                        PosLabeledMoney('Est. cost ', pesos(item.cost ?? 0)),
                        PosLabeledMoney(
                          'Est. profit ',
                          pesos(item.profit ?? item.amount),
                        ),
                        PosLabeledMoney(
                          'Margin ',
                          _percent(item.marginPercent),
                        ),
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

  Future<void> _details(SoldItem item) async {
    final receiptId = await showPosSheet<int>(
      context: context,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: PosStyle.page,
        children: [
          Text(item.name, style: PosStyle.section),
          for (final sale in item.sales)
            ListTile(
              title: Text(saleDateTime(sheetContext, sale.date)),
              subtitle: PosLabeledMoney(
                '${sale.cashier} · ${posCount(sale.quantity, 'unit')} · ',
                pesos(sale.amount),
              ),
              onTap: () => Navigator.pop(sheetContext, sale.receiptId),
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

class _SalesFilterHeader extends SliverPersistentHeaderDelegate {
  const _SalesFilterHeader({required this.child});

  final Widget child;

  @override
  double get minExtent => 126;

  @override
  double get maxExtent => 126;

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
  return [1, 2, 2.5, 5, 10]
      .map((step) => (step * magnitude).round())
      .firstWhere((step) => step >= target);
}

String _wholePesos(int amount) =>
    '${amount < 0 ? '-P' : 'P'}${amount.abs().toString().replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (digit) => '${digit[0]},')}';

String _percent(double? value) =>
    value == null ? '—' : '${value.toStringAsFixed(1)}%';

class _RangeChart extends StatelessWidget {
  const _RangeChart({
    required this.buckets,
    required this.profitBuckets,
    required this.expenseBuckets,
    required this.chartMode,
    required this.selected,
    required this.onSelect,
  });
  final List<SalesBucket> buckets;
  final List<ProfitBucket> profitBuckets;
  final List<SalesBucket> expenseBuckets;
  final int chartMode;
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
    final points = [
      for (final bucket in buckets)
        (
          start: bucket.start,
          value: switch (chartMode) {
            1 =>
              profitBuckets
                      .where((profit) => profit.start == bucket.start)
                      .firstOrNull
                      ?.profit ??
                  0,
            2 =>
              expenseBuckets
                      .where((expense) => expense.start == bucket.start)
                      .firstOrNull
                      ?.total ??
                  0,
            _ => bucket.total,
          },
        ),
    ];
    final minValue = points.fold<int>(
      0,
      (min, point) => math.min(min, point.value),
    );
    final maxValue = points.fold<int>(
      0,
      (max, point) => math.max(max, point.value),
    );
    final step = _axisStep(maxValue - minValue);
    final topPesos = maxValue == 0 && minValue == 0
        ? step
        : maxValue <= 0
        ? 0
        : (maxValue / 100 / step).ceil() * step;
    final bottomPesos = minValue >= 0
        ? 0
        : (minValue / 100 / step).floor() * step;
    final plotRange = math.max(step, topPesos - bottomPesos).toDouble();
    final tickValues = [
      for (var value = topPesos; value >= bottomPesos; value -= step) value,
    ];
    const plotHeight = 148.0;
    final textScaler = MediaQuery.textScalerOf(context);
    final labelStyle = PosStyle.chartLabel;
    final labelHeight =
        textScaler.scale(labelStyle.fontSize!) * labelStyle.height! +
        PosStyle.ring;
    final ticks = tickValues.map(_wholePesos).toList();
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
              for (var tick = 0; tick < ticks.length; tick++)
                if (tickWidths[tick] <= axisWidth - PosStyle.small)
                  Positioned(
                    top:
                        labelHeight +
                        (topPesos - tickValues[tick]) / plotRange * plotHeight -
                        labelHeight / 2,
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
              final minCellWidth = math.max(
                64.0,
                points.fold<double>(
                  0,
                  (width, point) => math.max(
                    width,
                    _labelWidth(
                          context,
                          _wholePesos(point.value),
                          PosStyle.chartMoney,
                        ) +
                        PosStyle.gap,
                  ),
                ),
              );
              final cellWidth = math.max(
                minCellWidth,
                constraints.maxWidth / points.length,
              );
              final scrolls =
                  points.length > 7 ||
                  cellWidth * points.length > constraints.maxWidth;
              final plot = Row(
                children: [
                  for (final (index, point) in points.indexed)
                    SizedBox(
                      width: cellWidth,
                      child: _bar(
                        context,
                        start: point.start,
                        value: point.value,
                        width: cellWidth,
                        plotHeight: plotHeight,
                        labelHeight: labelHeight,
                        topPesos: topPesos,
                        bottomPesos: bottomPesos,
                        plotRange: plotRange,
                        tickCount: tickValues.length,
                        chartMode: chartMode,
                        label:
                            index % labelStride == 0 ||
                                point.start == selected ||
                                index == points.length - 1
                            ? daily
                                  ? '${point.start.day}'
                                  : weekly
                                  ? '${point.start.month}/${point.start.day}'
                                  : _months[point.start.month - 1]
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
    required DateTime start,
    required int value,
    required double width,
    required double plotHeight,
    required double labelHeight,
    required int topPesos,
    required int bottomPesos,
    required double plotRange,
    required int tickCount,
    required int chartMode,
    required String label,
  }) {
    final active = start == selected;
    final color = chartMode == 1
        ? value < 0
              ? PosStyle.error
              : PosStyle.profit
        : chartMode == 2
        ? PosStyle.low
        : PosStyle.blue;
    final amount = _wholePesos((value / 100).round());
    final showAmount =
        value != 0 &&
        _labelWidth(context, amount, PosStyle.chartMoney) <=
            width - PosStyle.ring;
    final showLabel =
        label.isNotEmpty &&
        _labelWidth(context, label, PosStyle.chartLabel) <=
            width - PosStyle.ring;
    final zeroY = topPesos / plotRange * plotHeight;
    final height = value == 0
        ? 3.0
        : value.abs() / 100 / plotRange * plotHeight;
    final barTop = value >= 0 ? zeroY - height : zeroY;
    void select() => onSelect(start);
    return Semantics(
      label: '${_date(start)}, ${value == 0 ? pesos(value) : amount}',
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
                for (var tick = 0; tick < tickCount; tick++)
                  Positioned(
                    top: labelHeight + tick * plotHeight / (tickCount - 1),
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
                  top: labelHeight + barTop,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        border: active
                            ? Border.all(color: PosStyle.navy, width: 2)
                            : null,
                        borderRadius: BorderRadius.circular(PosStyle.ring),
                      ),
                      child: SizedBox(width: 18, height: height),
                    ),
                  ),
                ),
                if (showAmount)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: value >= 0
                        ? math.max(0, labelHeight + barTop - labelHeight)
                        : math.min(
                            labelHeight + plotHeight,
                            labelHeight + zeroY + height,
                          ),
                    child: Center(
                      child: Text(
                        amount,
                        style: PosStyle.chartMoney.copyWith(
                          color: value < 0
                              ? PosStyle.error
                              : PosStyle.secondary,
                        ),
                        maxLines: 1,
                      ),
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
  const SaleCard({super.key, required this.sale, this.adminProfit});
  final SaleTransaction sale;
  final AdminSaleProfit? adminProfit;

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
          if (adminProfit != null)
            Text(
              'Est. profit ${pesos(adminProfit!.profit)}',
              style: PosStyle.subtitle.copyWith(
                color: adminProfit!.profit < 0
                    ? PosStyle.error
                    : PosStyle.success,
              ),
            ),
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
