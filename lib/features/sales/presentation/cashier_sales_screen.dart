import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/sales_repository.dart';
import '../domain/sales_range.dart';
import 'cashier_sale_card.dart';
import 'sales_period_picker.dart';

class CashierSalesScreen extends ConsumerStatefulWidget {
  const CashierSalesScreen({super.key});

  @override
  ConsumerState<CashierSalesScreen> createState() => _CashierSalesScreenState();
}

class _CashierSalesScreenState extends ConsumerState<CashierSalesScreen> {
  final _searchController = TextEditingController();
  final _search = ValueNotifier<String>('');
  bool _items = false;
  bool _sortByName = false;
  SalesRange? _range;
  String _period = '';

  @override
  void dispose() {
    _searchController.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickPeriod(SalesRange current) async {
    final selection = await showSalesPeriodPicker(
      context: context,
      current: current,
      cashier: true,
    );
    if (!mounted || selection == null) return;
    setState(() {
      _period = selection.label;
      _range = selection.range;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final today = localDay(ref.read(salesCalendarClockProvider)());
    final range = _range ?? SalesRange(today, today);
    final provider = cashierSalesProvider(range);
    final data = ref.watch(provider);
    final detail = range.start == range.end
        ? MaterialLocalizations.of(context).formatMediumDate(range.end)
        : '${MaterialLocalizations.of(context).formatMediumDate(range.start!)} – ${MaterialLocalizations.of(context).formatMediumDate(range.end)}';

    return CustomScrollView(
      key: const ValueKey('cashier-sales-scroll-view'),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: Semantics(
              header: true,
              child: Text(l10n.salesTitle, style: AppType.title),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(
                    l10n.salesTabReceipts,
                    semanticsLabel: l10n.salesTransactions,
                    textAlign: TextAlign.center,
                  ),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.salesTabItems, textAlign: TextAlign.center),
                ),
              ],
              selected: {_items},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                _searchController.clear();
                _search.value = '';
                setState(() => _items = selection.single);
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.md,
              AppSpace.lg,
              AppSpace.xs,
            ),
            child: OutlinedButton(
              key: const ValueKey('sales-period-button'),
              onPressed: () => _pickPeriod(range),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpace.largeTarget),
                alignment: Alignment.centerLeft,
                shape: const StadiumBorder(),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(_period.isEmpty ? l10n.salesToday : _period),
                  ),
                  const Icon(Icons.keyboard_arrow_down_outlined),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.xs,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: Text(detail, style: AppType.secondary),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              0,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: AppSearchField(
              label: _items
                  ? l10n.salesSearchNameBarcode
                  : l10n.salesSearchReceiptNumber,
              hint: _items
                  ? l10n.salesSearchNameBarcodeHint
                  : l10n.salesReceiptNumberHint,
              controller: _searchController,
              onChanged: (value) => _search.value = value.trim().toLowerCase(),
            ),
          ),
        ),
        if (_items)
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerRight,
              child: PopupMenuButton<bool>(
                tooltip: l10n.salesSortItems,
                onSelected: (value) => setState(() => _sortByName = value),
                itemBuilder: (_) => [
                  PopupMenuItem(value: false, child: Text(l10n.salesMostSold)),
                  PopupMenuItem(
                    value: true,
                    child: Text(l10n.salesAlphabetical),
                  ),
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
                      Text(
                        _sortByName
                            ? l10n.salesAlphabetical
                            : l10n.salesMostSold,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ...data.when(
          loading: () => [
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpace.page,
                child: LoadingSkeleton(label: l10n.salesLoading),
              ),
            ),
          ],
          error: (_, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpace.page,
                child: ErrorState(
                  message: l10n.salesCouldNotLoad,
                  retry: () => ref.invalidate(provider),
                ),
              ),
            ),
          ],
          data: (report) => [
            ValueListenableBuilder<String>(
              valueListenable: _search,
              builder: (context, query, _) {
                if (_items) {
                  final items = report.items.where((item) {
                    return item.name.toLowerCase().contains(query) ||
                        (item.barcode?.toLowerCase().contains(query) ?? false);
                  }).toList();
                  if (_sortByName) {
                    items.sort(
                      (a, b) =>
                          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                    );
                  }
                  return SliverList.builder(
                    itemCount: items.isEmpty ? 1 : items.length,
                    itemBuilder: (context, index) => items.isEmpty
                        ? _empty(
                            l10n.salesNoItemsInPeriod,
                            Icons.inventory_2_outlined,
                          )
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.lg,
                              0,
                              AppSpace.lg,
                              AppSpace.md,
                            ),
                            child: AppCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          items[index].name,
                                          style: AppType.row,
                                        ),
                                        const SizedBox(height: AppSpace.xs),
                                        Text(
                                          items[index].category,
                                          style: AppType.secondary,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpace.sm),
                                  AppBadge(
                                    label: l10n.countUnits(
                                      items[index].quantity,
                                    ),
                                    foreground: AppColors.info,
                                    background: AppColors.background,
                                  ),
                                ],
                              ),
                            ),
                          ),
                  );
                }
                final needle = query.replaceFirst(RegExp(r'^#'), '');
                final receipts = report.transactions
                    .where((sale) => sale.id.toString().contains(needle))
                    .toList();
                var previousDay = '';
                final rows = <({CashierSaleTransaction? sale, String? day})>[];
                for (final sale in receipts) {
                  final day = MaterialLocalizations.of(context)
                      .formatMediumDate(sale.createdAt);
                  if (day != previousDay) {
                    rows.add((sale: null, day: day));
                    previousDay = day;
                  }
                  rows.add((sale: sale, day: null));
                }
                return SliverList.builder(
                  itemCount: rows.isEmpty ? 1 : rows.length,
                  itemBuilder: (context, index) {
                    if (rows.isEmpty) {
                      return _empty(
                        l10n.salesNoTransactionsInPeriod,
                        Icons.receipt_long_outlined,
                      );
                    }
                    final row = rows[index];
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
                          child: Text(day, style: AppType.section),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.lg,
                        0,
                        AppSpace.lg,
                        AppSpace.md,
                      ),
                      child: CashierSaleCard(sale: row.sale!),
                    );
                  },
                );
              },
            ),
          ],
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xl)),
      ],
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
        ],
      ),
    ),
  );
}
