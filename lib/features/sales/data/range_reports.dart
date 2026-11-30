part of 'sales_repository.dart';

final rangeSalesProvider = FutureProvider.autoDispose
    .family<RangeSalesReport, SalesRange>((ref, range) {
      ref.watch(sessionProvider);
      return ref.watch(salesRepositoryProvider).rangeReport(range);
    });

extension SalesDateReporting on SalesRepository {
  Future<RangeSalesReport> rangeReport(SalesRange range) async {
    final session = _authorize();
    final report = await _db.transaction(() async {
      final start = range.start;
      final where = start == null
          ? 's.created_at < ?'
          : 's.created_at >= ? AND s.created_at < ?';
      final args = [
        if (start != null) Variable(_utcString(start)),
        Variable(_utcString(range.endExclusive)),
      ];
      final rows = await _db
          .customSelect(
            '$_salesQuery WHERE $where ORDER BY s.created_at DESC, s.id DESC',
            variables: args,
          )
          .get();
      final sales = rows.map(_sale).toList();
      final first =
          start ?? (sales.isEmpty ? range.end : localDay(sales.last.createdAt));

      final lines = await _db
          .customSelect(
            'SELECT i.sale_id, i.product_id, i.product_name, i.quantity, i.unit_price, '
            'p.name AS current_name, p.barcode '
            '${session.isAdmin ? ', p.cost' : ''} '
            'FROM sale_items i JOIN sales s ON s.id = i.sale_id '
            'LEFT JOIN products p ON p.id = i.product_id '
            'LEFT JOIN sale_reversals r ON r.sale_id = s.id '
            'WHERE $where AND r.sale_id IS NULL ORDER BY i.sale_id, i.id',
            variables: args,
          )
          .get();
      final bySale = <int, List<QueryRow>>{};
      for (final line in lines) {
        bySale.putIfAbsent(line.read<int>('sale_id'), () => []).add(line);
      }

      final builders = <Object, _SoldItemBuilder>{};
      var total = 0;
      var count = 0;
      final buckets = _BucketTotals(first, range.end);
      for (final sale in sales) {
        if (sale.reversal != null) continue;
        total += sale.total;
        count++;
        buckets.add(sale);
        final saleLines = bySale[sale.id] ?? const [];
        final gross = saleLines.fold(
          BigInt.zero,
          (sum, line) => sum + _gross(line),
        );
        var cumulative = BigInt.zero;
        var allocated = 0;
        for (final line in saleLines) {
          cumulative += _gross(line);
          final next = gross == BigInt.zero
              ? 0
              : (cumulative * BigInt.from(sale.total) ~/ gross).toInt();
          final amount = next - allocated;
          allocated = next;
          final id = line.readNullable<int>('product_id');
          final name = line.read<String>('product_name');
          final item = builders.putIfAbsent(
            id ?? name,
            () => _SoldItemBuilder(
              line.readNullable<String>('current_name') ?? name,
              line.readNullable<String>('barcode'),
            ),
          );
          final quantity = line.read<int>('quantity');
          final unitCost = session.isAdmin
              ? line.readNullable<int>('cost')
              : null;
          item.add((
            receiptId: sale.id,
            date: sale.createdAt,
            cashier: sale.cashier,
            quantity: quantity,
            amount: amount,
          ), unitCost);
        }
      }

      return RangeSalesReport(
        range: range,
        start: first,
        transactions: List.unmodifiable(sales),
        items: List.unmodifiable(builders.values.map((item) => item.build())),
        buckets: buckets.build(),
        total: total,
        count: count,
      );
    });
    _checkSession(session);
    return report;
  }

  Future<Uint8List> exportRange(SalesRange range, {required bool items}) async {
    final session = _authorize(admin: true);
    final report = await rangeReport(range);
    _checkSession(session);
    final workbook = Excel.createExcel();
    final name = items ? 'Items Sold' : 'Summary';
    workbook.rename('Sheet1', name);
    final sheet = workbook[name];
    sheet.appendRow([
      TextCellValue('Period'),
      TextCellValue('${isoDay(report.start)} to ${isoDay(range.end)}'),
    ]);
    sheet.appendRow([
      TextCellValue('Net sales (centavos)'),
      IntCellValue(report.total),
    ]);
    sheet.appendRow([
      TextCellValue(items ? 'Units sold' : 'Completed transactions'),
      IntCellValue(items ? report.quantity : report.count),
    ]);
    if (items) {
      sheet.appendRow([
        TextCellValue('Different products'),
        IntCellValue(report.items.length),
      ]);
      sheet.appendRow(
        _headers([
          'Product',
          'Barcode',
          'Quantity',
          'Net sales (centavos)',
          'Cost estimate (centavos)',
          'Profit estimate (centavos)',
        ]),
      );
      for (final item in report.items) {
        sheet.appendRow([
          TextCellValue(item.name),
          TextCellValue(item.barcode ?? ''),
          IntCellValue(item.quantity),
          IntCellValue(item.amount),
          if (item.cost case final cost?) IntCellValue(cost) else null,
          if (item.profit case final profit?) IntCellValue(profit) else null,
        ]);
      }
    } else {
      sheet.appendRow(
        _headers([
          'Chart period start',
          'Net sales (centavos)',
          'Completed transactions',
        ]),
      );
      for (final bucket in report.buckets) {
        sheet.appendRow([
          TextCellValue(isoDay(bucket.start)),
          IntCellValue(bucket.total),
          IntCellValue(bucket.count),
        ]);
      }
      final transactions = workbook['Transactions'];
      transactions.appendRow(
        _headers([
          'Receipt',
          'Local time',
          'Cashier',
          'Quantity',
          'Net sales (centavos)',
          'Discount (centavos)',
          'Cash (centavos)',
          'Change (centavos)',
          'Status',
        ]),
      );
      for (final sale in report.transactions) {
        transactions.appendRow([
          IntCellValue(sale.id),
          TextCellValue(sale.createdAt.toString()),
          TextCellValue(sale.cashier),
          IntCellValue(sale.quantity),
          IntCellValue(sale.total),
          IntCellValue(sale.discount),
          IntCellValue(sale.cash),
          IntCellValue(sale.cash - sale.total),
          TextCellValue(sale.reversal?.label ?? 'Paid'),
        ]);
      }
    }
    final bytes = workbook.encode();
    if (bytes == null) {
      throw const SalesException('Could not create the Excel workbook.');
    }
    return Uint8List.fromList(bytes);
  }
}

List<TextCellValue> _headers(List<String> values) =>
    values.map(TextCellValue.new).toList();

BigInt _gross(QueryRow line) =>
    BigInt.from(line.read<int>('quantity')) *
    BigInt.from(line.read<int>('unit_price'));

class _SoldItemBuilder {
  _SoldItemBuilder(this.name, this.barcode);
  final String name;
  final String? barcode;
  final sales = <ItemSale>[];
  int quantity = 0;
  int amount = 0;
  int? cost = 0;

  void add(ItemSale sale, int? unitCost) {
    sales.add(sale);
    quantity += sale.quantity;
    amount += sale.amount;
    cost = cost == null || unitCost == null
        ? null
        : cost! + unitCost * sale.quantity;
  }

  SoldItem build() => SoldItem(
    name: name,
    barcode: barcode,
    quantity: quantity,
    amount: amount,
    cost: cost,
    sales: List.unmodifiable(sales),
  );
}

class _BucketTotals {
  _BucketTotals(DateTime first, DateTime last) {
    final daily = !last.isAfter(nextDay(first, 30));
    final weekly =
        !daily &&
        last.isBefore(DateTime(first.year, first.month + 6, first.day));
    for (var day = first; !day.isAfter(last);) {
      starts.add(day);
      day = daily || weekly
          ? nextDay(day, daily ? 1 : 7)
          : DateTime(day.year, day.month + 1);
    }
    totals = List.filled(starts.length, 0);
    counts = List.filled(starts.length, 0);
  }

  final starts = <DateTime>[];
  late final List<int> totals;
  late final List<int> counts;

  void add(SaleTransaction sale) {
    final index = starts.lastIndexWhere(
      (start) => !sale.createdAt.isBefore(start),
    );
    totals[index] += sale.total;
    counts[index]++;
  }

  List<SalesBucket> build() => [
    for (final (index, start) in starts.indexed)
      (start: start, total: totals[index], count: counts[index]),
  ];
}
