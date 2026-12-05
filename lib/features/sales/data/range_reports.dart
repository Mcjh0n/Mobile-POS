part of 'sales_repository.dart';

final rangeSalesProvider = FutureProvider.autoDispose
    .family<RangeSalesReport, SalesRange>((ref, range) {
      _requireSalesReportAccess(ref.watch(sessionProvider));
      return ref.watch(salesRepositoryProvider).rangeReport(range);
    });

final cashierSalesProvider = FutureProvider.autoDispose
    .family<CashierSales, SalesRange>((ref, range) {
      ref.watch(sessionProvider);
      return ref.watch(salesRepositoryProvider).cashierSales(range);
    });

(String, List<Variable<String>>) _cashierWindow(SalesRange range) {
  final today = localDay(DateTime.now());
  final earliest = nextDay(today, -6);
  final start = range.start;
  final end = range.end.isAfter(today) ? today : range.end;
  return (
    's.created_at >= ? AND s.created_at < ?',
    [
      Variable(
        _utcString(
          start == null || start.isBefore(earliest) ? earliest : start,
        ),
      ),
      Variable(_utcString(nextDay(end))),
    ],
  );
}

extension SalesDateReporting on SalesRepository {
  Future<CashierSales> cashierSales(SalesRange range) async {
    final session = _authorize();
    final (filter, args) = _cashierWindow(range);
    final data = await _db.transaction(() async {
      final receipts = await _db
          .customSelect(
            'SELECT s.id, s.created_at, u.name AS cashier, r.kind AS reversal, '
            'COALESCE((SELECT SUM(i.quantity) FROM sale_items i WHERE i.sale_id = s.id), 0) AS quantity '
            'FROM sales s JOIN users u ON u.id = s.user_id '
            'LEFT JOIN sale_reversals r ON r.sale_id = s.id '
            'WHERE $filter ORDER BY s.created_at DESC, s.id DESC',
            variables: args,
          )
          .get();
      final items = await _db.customSelect('''
        SELECT COALESCE(MAX(p.name), MIN(i.product_name)) AS name,
          COALESCE(MAX(p.category), 'Uncategorized') AS category,
          MAX(p.barcode) AS barcode, SUM(i.quantity) AS quantity
        FROM sale_items i JOIN sales s ON s.id = i.sale_id
        LEFT JOIN sale_reversals r ON r.sale_id = s.id
        LEFT JOIN products p ON p.id = i.product_id
        WHERE r.sale_id IS NULL AND $filter
        GROUP BY i.product_id, CASE WHEN i.product_id IS NULL THEN i.product_name END
        ORDER BY quantity DESC, name COLLATE NOCASE
        ''', variables: args).get();
      return (
        transactions: List<CashierSaleTransaction>.unmodifiable([
          for (final row in receipts)
            (
              id: row.read<int>('id'),
              createdAt: DateTime.parse('${row.read<String>('created_at')}Z')
                  .toLocal(),
              cashier: row.read<String>('cashier'),
              quantity: row.read<int>('quantity'),
              reversal: switch (row.readNullable<String>('reversal')) {
                final kind? => SaleReversal.values.byName(kind),
                null => null,
              },
            ),
        ]),
        items: List<CashierSoldItem>.unmodifiable([
          for (final row in items)
            (
              name: row.read<String>('name'),
              category: row.read<String>('category'),
              barcode: row.readNullable<String>('barcode'),
              quantity: row.read<int>('quantity'),
            ),
        ]),
      );
    });
    _checkSession(session);
    return data;
  }

  Future<RangeSalesReport> rangeReport(SalesRange range) async {
    final session = _authorize(admin: true);
    final report = await _db.transaction(() async {
      final admin = session.isAdmin;
      final filter = range.start == null
          ? 's.created_at < ?'
          : 's.created_at >= ? AND s.created_at < ?';
      final filterArgs = [
        if (range.start case final start?) Variable(_utcString(start)),
        Variable(_utcString(range.endExclusive)),
      ];
      final rows = await _db
          .customSelect(
            '$_salesQuery WHERE $filter ORDER BY s.created_at DESC, s.id DESC',
            variables: filterArgs,
          )
          .get();
      final sales = rows.map(_sale).toList(growable: false);
      final start =
          range.start ??
          (sales.isEmpty ? range.end : localDay(sales.last.createdAt));
      final summary = await _rangeSummary(filter, filterArgs, admin: admin);
      final buckets = await _rangeBuckets(
        start,
        range.end,
        admin: admin,
        filterStart: range.start ?? start,
        filterEnd: range.endExclusive,
      );
      final items = await _rangeItems(filter, filterArgs, admin: admin);
      return RangeSalesReport(
        range: range,
        start: start,
        transactions: List.unmodifiable(sales),
        items: List.unmodifiable(items),
        buckets: List.unmodifiable(buckets.sales),
        total: summary.total,
        count: summary.count,
        totalQuantity: summary.quantity,
        adminProfit: admin
            ? AdminProfitSummary(
                cost: summary.cost,
                profit: summary.profit,
                noCostItems: summary.noCostItems,
                estimatedItems: summary.estimatedItems,
                transactions: summary.transactions,
                buckets: List.unmodifiable(buckets.profit),
              )
            : null,
        expenseBuckets: List.unmodifiable(buckets.expenses),
      );
    });
    _checkSession(session);
    return report;
  }

  Future<
    ({
      int total,
      int count,
      int quantity,
      int cost,
      int profit,
      int noCostItems,
      int estimatedItems,
      Map<int, AdminSaleProfit> transactions,
    })
  >
  _rangeSummary(
    String filter,
    List<Variable<Object>> args, {
    required bool admin,
  }) async {
    final costJoin = admin
        ? '''LEFT JOIN (
          SELECT sale_id,
            SUM(quantity) AS quantity,
            SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS cost,
            SUM(CASE WHEN unit_cost IS NULL OR unit_cost = 0 THEN quantity ELSE 0 END) AS no_cost_items,
            SUM(CASE WHEN is_cost_estimated = 1 AND unit_cost > 0 THEN quantity ELSE 0 END) AS estimated_items
          FROM sale_items GROUP BY sale_id
        ) c ON c.sale_id = s.id'''
        : '''LEFT JOIN (
          SELECT sale_id, SUM(quantity) AS quantity
          FROM sale_items GROUP BY sale_id
        ) c ON c.sale_id = s.id''';
    final summary = await _db
        .customSelect(
          'SELECT COUNT(*) AS count, COALESCE(SUM(s.total), 0) AS total '
          ', COALESCE(SUM(c.quantity), 0) AS quantity '
          '${admin ? ', COALESCE(SUM(c.cost), 0) AS cost, COALESCE(SUM(s.total - COALESCE(c.cost, 0)), 0) AS profit, COALESCE(SUM(c.no_cost_items), 0) AS no_cost_items, COALESCE(SUM(c.estimated_items), 0) AS estimated_items' : ''} '
          'FROM sales s LEFT JOIN sale_reversals r ON r.sale_id = s.id '
          '$costJoin WHERE r.sale_id IS NULL AND $filter',
          variables: args,
        )
        .getSingle();

    final bySale = <int, AdminSaleProfit>{};
    if (admin) {
      final rows = await _db
          .customSelect(
            'SELECT s.id, s.total, COALESCE(c.cost, 0) AS cost, '
            'COALESCE(c.no_cost_items, 0) AS no_cost_items '
            'FROM sales s LEFT JOIN sale_reversals r ON r.sale_id = s.id '
            'LEFT JOIN (SELECT sale_id, '
            'SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS cost, '
            'SUM(CASE WHEN unit_cost IS NULL OR unit_cost = 0 THEN quantity ELSE 0 END) AS no_cost_items '
            'FROM sale_items GROUP BY sale_id) c ON c.sale_id = s.id '
            'WHERE r.sale_id IS NULL AND $filter',
            variables: args,
          )
          .get();
      for (final row in rows) {
        final cost = row.read<int>('cost');
        // Est. profit = sum((unit price - unit cost) x quantity) - the full sale discount.
        // Net sales are sale.total (paid after discount); margin = profit / net sales.
        // Reversed sales are excluded, and a lower total after a partial refund
        // reduces both net sales and profit by that same refunded amount.
        bySale[row.read<int>('id')] = AdminSaleProfit(
          cost: cost,
          profit: row.read<int>('total') - cost,
          noCostItems: row.read<int>('no_cost_items'),
        );
      }
    }
    return (
      total: summary.read<int>('total'),
      count: summary.read<int>('count'),
      quantity: summary.read<int>('quantity'),
      cost: admin ? summary.read<int>('cost') : 0,
      profit: admin ? summary.read<int>('profit') : 0,
      noCostItems: admin ? summary.read<int>('no_cost_items') : 0,
      estimatedItems: admin ? summary.read<int>('estimated_items') : 0,
      transactions: bySale,
    );
  }

  Future<
    ({
      List<SalesBucket> sales,
      List<ProfitBucket> profit,
      List<SalesBucket> expenses,
    })
  >
  _rangeBuckets(
    DateTime first,
    DateTime last, {
    required bool admin,
    required DateTime filterStart,
    required DateTime filterEnd,
  }) async {
    final plan = _RangeBucketPlan(first, last);
    final caseSql = [
      for (var index = 0; index < plan.starts.length; index++)
        'WHEN s.created_at >= ? AND s.created_at < ? THEN $index',
    ].join(' ');
    final boundaryArgs = <Variable<Object>>[];
    for (final start in plan.starts) {
      boundaryArgs
        ..add(Variable(_utcString(start)))
        ..add(Variable(_utcString(plan.next(start))));
    }
    final costJoin = admin
        ? 'LEFT JOIN (SELECT sale_id, SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS cost FROM sale_items GROUP BY sale_id) c ON c.sale_id = s.id'
        : '';
    final rows = await _db
        .customSelect(
          'SELECT CASE $caseSql ELSE -1 END AS bucket_index, '
          'COALESCE(SUM(s.total), 0) AS total, COUNT(*) AS count '
          '${admin ? ', COALESCE(SUM(c.cost), 0) AS cost, COALESCE(SUM(s.total - COALESCE(c.cost, 0)), 0) AS profit' : ''} '
          'FROM sales s LEFT JOIN sale_reversals r ON r.sale_id = s.id $costJoin '
          'WHERE r.sale_id IS NULL AND s.created_at >= ? AND s.created_at < ? '
          'GROUP BY bucket_index',
          variables: [
            ...boundaryArgs,
            Variable(_utcString(filterStart)),
            Variable(_utcString(filterEnd)),
          ],
        )
        .get();
    final totals = List<int>.filled(plan.starts.length, 0);
    final counts = List<int>.filled(plan.starts.length, 0);
    final profits = List<int>.filled(plan.starts.length, 0);
    final costs = List<int>.filled(plan.starts.length, 0);
    final expenses = List<int>.filled(plan.starts.length, 0);
    for (final row in rows) {
      final index = row.read<int>('bucket_index');
      if (index < 0 || index >= plan.starts.length) continue;
      totals[index] = row.read<int>('total');
      counts[index] = row.read<int>('count');
      if (admin) {
        costs[index] = row.read<int>('cost');
        profits[index] = row.read<int>('profit');
      }
    }
    if (admin) {
      final expenseCaseSql = [
        for (var index = 0; index < plan.starts.length; index++)
          'WHEN e.expense_date >= ? AND e.expense_date < ? THEN $index',
      ].join(' ');
      final expenseBoundaryArgs = <Variable<Object>>[];
      for (final start in plan.starts) {
        expenseBoundaryArgs
          ..add(Variable(start.toUtc().toIso8601String()))
          ..add(Variable(plan.next(start).toUtc().toIso8601String()));
      }
      final expenseRows = await _db
          .customSelect(
            'SELECT CASE $expenseCaseSql ELSE -1 END AS bucket_index, '
            'COALESCE(SUM(e.amount_centavos),0) AS total '
            'FROM expenses e WHERE e.voided_at IS NULL AND '
            'e.expense_date >= ? AND e.expense_date < ? GROUP BY bucket_index',
            variables: [
              ...expenseBoundaryArgs,
              Variable(filterStart.toUtc().toIso8601String()),
              Variable(filterEnd.toUtc().toIso8601String()),
            ],
          )
          .get();
      for (final row in expenseRows) {
        final index = row.read<int>('bucket_index');
        if (index >= 0 && index < expenses.length) {
          expenses[index] = row.read<int>('total');
        }
      }
    }
    return (
      sales: [
        for (final (index, start) in plan.starts.indexed)
          (start: start, total: totals[index], count: counts[index]),
      ],
      profit: [
        for (final (index, start) in plan.starts.indexed)
          (start: start, cost: costs[index], profit: profits[index]),
      ],
      expenses: [
        for (final (index, start) in plan.starts.indexed)
          (start: start, total: expenses[index], count: 0),
      ],
    );
  }

  Future<List<SoldItem>> _rangeItems(
    String filter,
    List<Variable<Object>> args, {
    required bool admin,
  }) async {
    final costColumns = admin
        ? 'SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS item_cost, '
              'SUM(CASE WHEN unit_cost IS NULL OR unit_cost = 0 THEN quantity ELSE 0 END) AS no_cost_quantity'
        : '0 AS item_cost, 0 AS no_cost_quantity';
    final source =
        '''
      WITH line_amounts AS (
        SELECT i.id, i.sale_id, i.product_id, i.product_name, i.quantity,
          i.unit_price, s.created_at, s.total, u.name AS cashier,
          p.name AS current_name, p.barcode,
          ${admin ? 'i.unit_cost, i.is_cost_estimated,' : ''}
          i.discount_centavos, i.cart_discount_share, s.discount AS cart_discount,
          (i.unit_price * i.quantity) AS gross_amount,
          COALESCE(i.line_net, i.unit_price * i.quantity) AS line_net,
          SUM(COALESCE(i.line_net, i.unit_price * i.quantity)) OVER (PARTITION BY i.sale_id) AS subtotal,
          SUM(COALESCE(i.line_net, i.unit_price * i.quantity)) OVER (
            PARTITION BY i.sale_id ORDER BY i.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
          ) AS cumulative_net
        FROM sale_items i JOIN sales s ON s.id = i.sale_id
        JOIN users u ON u.id = s.user_id
        LEFT JOIN sale_reversals r ON r.sale_id = s.id
        LEFT JOIN products p ON p.id = i.product_id
        WHERE r.sale_id IS NULL AND $filter
      ), allocated AS (
        SELECT *, CASE
          WHEN cart_discount_share IS NOT NULL AND subtotal - cart_discount = total
            THEN line_net - cart_discount_share
          WHEN subtotal = 0 THEN 0
          ELSE CAST(cumulative_net * total / subtotal AS INTEGER) -
               CAST((cumulative_net - line_net) * total / subtotal AS INTEGER)
        END AS net_amount
        FROM line_amounts
      )
      ''';
    final aggregates = await _db.customSelect('''$source
      SELECT CASE WHEN product_id IS NULL THEN 'name:' || product_name
        ELSE 'id:' || product_id END AS item_key,
        product_name, MAX(current_name) AS current_name,
        MAX(barcode) AS barcode, SUM(quantity) AS item_quantity,
        SUM(gross_amount) AS original_gross, SUM(discount_centavos) AS item_discount, SUM(net_amount) AS item_amount, $costColumns
      FROM allocated
      GROUP BY item_key
      ORDER BY item_key
      ''', variables: args).get();
    final builders = <String, _SoldItemBuilder>{};
    for (final row in aggregates) {
      final key = row.read<String>('item_key');
      final name = row.read<String>('product_name');
      builders[key] = _SoldItemBuilder(
        row.readNullable<String>('current_name') ?? name,
        row.readNullable<String>('barcode'),
        quantity: row.read<int>('item_quantity'),
        gross: row.read<int>('original_gross'),
        itemDiscount: row.read<int>('item_discount'),
        amount: row.read<int>('item_amount'),
        cost: row.read<int>('item_cost'),
        noCostQuantity: row.read<int>('no_cost_quantity'),
        admin: admin,
      );
    }
    final details = await _db.customSelect('''$source
      SELECT CASE WHEN product_id IS NULL THEN 'name:' || product_name
        ELSE 'id:' || product_id END AS item_key,
        sale_id, MIN(created_at) AS created_at, MAX(cashier) AS cashier,
        SUM(quantity) AS sale_quantity, SUM(net_amount) AS sale_amount
      FROM allocated
      GROUP BY item_key, sale_id
      ORDER BY item_key, sale_id
      ''', variables: args).get();
    for (final row in details) {
      final item = builders[row.read<String>('item_key')];
      if (item == null) continue;
      item.sales.add((
        receiptId: row.read<int>('sale_id'),
        date: DateTime.parse('${row.read<String>('created_at')}Z').toLocal(),
        cashier: row.read<String>('cashier'),
        quantity: row.read<int>('sale_quantity'),
        amount: row.read<int>('sale_amount'),
      ));
    }
    for (final item in builders.values) {
      item.sales.sort((a, b) => b.date.compareTo(a.date));
    }
    return [for (final item in builders.values) item.build()];
  }

  Future<Uint8List> exportRange(
    SalesRange range, {
    required bool items,
    String languageCode = 'en',
  }) async {
    final l10n = lookupAppLocalizations(Locale(languageCode));
    final session = _authorize(admin: true);
    final report = await rangeReport(range);
    _checkSession(session);
    final profit = report.adminProfit!;
    final expenseRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(amount_centavos),0) total FROM expenses WHERE voided_at IS NULL AND expense_date>=? AND expense_date<?',
          variables: [
            Variable((range.start ?? DateTime(2000)).toUtc().toIso8601String()),
            Variable(range.endExclusive.toUtc().toIso8601String()),
          ],
        )
        .getSingle();
    final expenseTotal = expenseRow.read<int>('total');
    final workbook = Excel.createExcel();
    final name = items ? 'Items Sold' : 'Summary';
    workbook.rename('Sheet1', name);
    final sheet = workbook[name];
    sheet.appendRow([
      TextCellValue(l10n.salesExportPeriod),
      TextCellValue(
        l10n.salesExportFromTo(isoDay(report.start), isoDay(range.end)),
      ),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportNetSales),
      excelPesos(report.total),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportEstimatedProfit),
      TextCellValue(l10n.salesExportProfitNote),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportEstimatedCost),
      excelPesos(profit.cost),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportEstimatedProfitPhp),
      excelPesos(profit.profit),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportMargin),
      DoubleCellValue(report.total == 0 ? 0 : profit.profit / report.total),
    ]);
    if (items) {
      sheet.appendRow([
        TextCellValue(l10n.salesExportUnitsSold),
        IntCellValue(report.quantity),
      ]);
      sheet.appendRow([
        TextCellValue(l10n.salesExportDifferentProducts),
        IntCellValue(report.items.length),
      ]);
      const headerRow = 8;
      const firstDataRow = 9;
      sheet.appendRow(
        _headers([
          l10n.exportProduct,
          l10n.exportBarcode,
          l10n.salesExportQuantity,
          l10n.salesExportAmount,
          l10n.salesExportCost,
          l10n.salesExportProfit,
          l10n.salesExportMargin,
          l10n.salesExportGross,
          l10n.salesExportItemDiscount,
          l10n.salesExportNet,
        ]),
      );
      for (final item in report.items) {
        final itemProfit = item.profit ?? 0;
        sheet.appendRow([
          safeExcelText(item.name),
          safeExcelText(item.barcode ?? ''),
          IntCellValue(item.quantity),
          excelPesos(item.amount),
          excelPesos(item.cost ?? 0),
          excelPesos(itemProfit),
          DoubleCellValue(item.amount == 0 ? 0 : itemProfit / item.amount),
          excelPesos(item.gross),
          excelPesos(item.itemDiscount),
          excelPesos(item.amount),
        ]);
      }
      final totalRow = firstDataRow + report.items.length;
      sheet.appendRow([
        TextCellValue(l10n.exportTotal),
        null,
        excelSum(2, firstDataRow, totalRow - 1),
        excelSum(3, firstDataRow, totalRow - 1),
        excelSum(4, firstDataRow, totalRow - 1),
        excelSum(5, firstDataRow, totalRow - 1),
        FormulaCellValue('IFERROR(F${totalRow + 1}/D${totalRow + 1},0)'),
        for (final column in [7, 8, 9])
          excelSum(column, firstDataRow, totalRow - 1),
      ]);
      formatExcelHeader(sheet, headerRow, 10);
      boldExcelRow(sheet, totalRow, 10);
      formatExcelColumns(
        sheet,
        firstRow: 1,
        rowCount: totalRow + 1,
        moneyColumns: [1, 3, 4, 5, 7, 8, 9],
        percentColumns: [6],
      );
      formatExcelCell(sheet, 5, 1, excelPercentStyle.numberFormat);
      final bytes = _encodeReport(workbook, {1: headerRow + 1});
      await writeSessionAudit(
        _db,
        session,
        action: 'excel_export',
        target: 'Items Sold',
        details: '${isoDay(report.start)} to ${isoDay(range.end)}',
      );
      return bytes;
    }

    const headerRow = 9;
    const firstDataRow = 10;
    sheet.appendRow([
      TextCellValue(l10n.salesExportCompletedTransactions),
      IntCellValue(report.count),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportExpenses),
      excelPesos(expenseTotal),
    ]);
    sheet.appendRow([
      TextCellValue(l10n.salesExportNetAfterExpenses),
      excelPesos(profit.profit - expenseTotal),
    ]);
    sheet.appendRow([]);
    sheet.appendRow(
      _headers([
        l10n.salesExportChartPeriodStart,
        l10n.salesExportAmount,
        l10n.salesExportCompletedTransactions,
        l10n.salesExportCost,
        l10n.salesExportProfit,
        l10n.salesExportMargin,
      ]),
    );
    for (final bucket in report.buckets) {
      final bucketProfit = profit.buckets.firstWhere(
        (row) => row.start == bucket.start,
      );
      sheet.appendRow([
        excelLocalDate(bucket.start),
        excelPesos(bucket.total),
        IntCellValue(bucket.count),
        excelPesos(bucketProfit.cost),
        excelPesos(bucketProfit.profit),
        DoubleCellValue(
          bucket.total == 0 ? 0 : bucketProfit.profit / bucket.total,
        ),
      ]);
    }
    final totalRow = firstDataRow + report.buckets.length;
    sheet.appendRow([
      TextCellValue(l10n.exportTotal),
      excelSum(1, firstDataRow, totalRow - 1),
      excelSum(2, firstDataRow, totalRow - 1),
      excelPesos(profit.cost),
      excelSum(4, firstDataRow, totalRow - 1),
      FormulaCellValue('IFERROR(E${totalRow + 1}/B${totalRow + 1},0)'),
    ]);
    formatExcelHeader(sheet, headerRow, 6);
    boldExcelRow(sheet, totalRow, 6);
    formatExcelColumns(
      sheet,
      firstRow: 1,
      rowCount: totalRow + 1,
      moneyColumns: [1, 3, 4],
      percentColumns: [5],
      dateColumns: [0],
    );
    formatExcelCell(sheet, 5, 1, excelPercentStyle.numberFormat);

    final transactions = workbook['Transactions'];
    transactions.appendRow(
      _headers([
        l10n.receiptNumberLabel,
        l10n.salesExportDateTime,
        l10n.salesExportCashier,
        l10n.salesExportQuantity,
        l10n.salesExportAmount,
        l10n.salesExportDiscount,
        l10n.salesExportCash,
        l10n.salesExportChange,
        l10n.exportStatus,
        l10n.salesExportCost,
        l10n.salesExportProfit,
        l10n.salesExportMargin,
        l10n.salesExportGross,
        l10n.salesExportItemDiscount,
        l10n.salesExportNet,
      ]),
    );
    for (final sale in report.transactions) {
      final saleProfit = profit.transactions[sale.id];
      final rowNumber = transactions.maxRows + 1;
      transactions.appendRow([
        IntCellValue(sale.id),
        excelLocalDate(sale.createdAt),
        safeExcelText(sale.cashier),
        IntCellValue(sale.quantity),
        excelPesos(sale.total),
        excelPesos(sale.discount),
        excelPesos(sale.cash),
        excelPesos(sale.cash - sale.total),
        TextCellValue(switch (sale.reversal) {
          SaleReversal.refunded => l10n.salesExportRefunded,
          SaleReversal.voided => l10n.salesExportVoided,
          null => l10n.salesExportPaid,
        }),
        excelPesos(saleProfit?.cost ?? 0),
        excelPesos(saleProfit?.profit ?? 0),
        DoubleCellValue(
          sale.total == 0 ? 0 : (saleProfit?.profit ?? 0) / sale.total,
        ),
        excelPesos(sale.gross),
        excelPesos(sale.itemDiscount),
        excelPesos(sale.total),
      ]);
      transactions.cell(CellIndex.indexByString('L$rowNumber')).value =
          FormulaCellValue('IFERROR(K$rowNumber/E$rowNumber,0)');
    }
    final transactionTotalRow = report.transactions.length + 1;
    final firstExcelRow = 2;
    transactions.appendRow([
      TextCellValue(l10n.exportTotal),
      null,
      null,
      for (final column in ['D', 'E', 'F', 'G', 'H'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"${l10n.salesExportPaid}",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
      null,
      for (final column in ['J', 'K'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"Paid",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
      FormulaCellValue(
        'IFERROR(K${transactionTotalRow + 1}/E${transactionTotalRow + 1},0)',
      ),
      for (final column in ['M', 'N', 'O'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"Paid",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
    ]);
    formatExcelHeader(transactions, 0, 15);
    boldExcelRow(transactions, transactionTotalRow, 15);
    formatExcelColumns(
      transactions,
      firstRow: 0,
      rowCount: transactionTotalRow + 1,
      moneyColumns: [4, 5, 6, 7, 9, 10, 12, 13, 14],
      percentColumns: [11],
      dateColumns: [1],
    );
    final bytes = _encodeReport(workbook, {1: headerRow + 1, 2: 1});
    await writeSessionAudit(
      _db,
      session,
      action: 'excel_export',
      target: 'Sales range',
      details: '${isoDay(report.start)} to ${isoDay(range.end)}',
    );
    return bytes;
  }
}

List<TextCellValue> _headers(List<String> values) =>
    values.map(TextCellValue.new).toList();

Uint8List _encodeReport(Excel workbook, Map<int, int> frozenRows) {
  try {
    return encodeExcel(workbook, frozenRows: frozenRows);
  } on FormatException catch (error) {
    throw SalesException(error.message);
  }
}

class _RangeBucketPlan {
  _RangeBucketPlan(this.first, this.last) {
    final span = last.difference(first).inDays;
    _unit = span <= 30
        ? _BucketUnit.day
        : span <= 183
        ? _BucketUnit.week
        : _BucketUnit.month;
    for (var value = first; !value.isAfter(last); value = next(value)) {
      starts.add(value);
    }
  }

  final DateTime first;
  final DateTime last;
  final starts = <DateTime>[];
  late final _BucketUnit _unit;

  DateTime next(DateTime value) => switch (_unit) {
    _BucketUnit.day => nextDay(value),
    _BucketUnit.week => nextDay(value, 7),
    _BucketUnit.month => DateTime(value.year, value.month + 1),
  };
}

enum _BucketUnit { day, week, month }

class _SoldItemBuilder {
  _SoldItemBuilder(
    this.name,
    this.barcode, {
    required this.quantity,
    required this.amount,
    required this.cost,
    required this.noCostQuantity,
    required this.gross,
    required this.itemDiscount,
    required this.admin,
  });
  final String name;
  final String? barcode;
  final bool admin;
  final sales = <ItemSale>[];
  final int quantity;
  final int amount;
  final int cost;
  final int noCostQuantity;
  final int gross, itemDiscount;

  SoldItem build() => SoldItem(
    name: name,
    barcode: barcode,
    quantity: quantity,
    amount: amount,
    gross: gross,
    itemDiscount: itemDiscount,
    cost: admin ? cost : null,
    noCostQuantity: noCostQuantity,
    sales: List.unmodifiable(sales),
  );
}
