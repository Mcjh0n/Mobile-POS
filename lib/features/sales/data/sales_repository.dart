import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/admin_pin.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/stock_repository.dart';
import '../../../core/utils/excel_utils.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../../cashier/domain/receipt.dart';
import '../../inventory/data/inventory_repository.dart';
import '../domain/sales_report.dart';
import '../domain/sales_range.dart';

part 'range_reports.dart';

final Provider<SalesRepository> salesRepositoryProvider =
    Provider<SalesRepository>(
      (ref) => SalesRepository(
        ref.watch(databaseProvider),
        () => ref.read(sessionProvider),
        () {
          ref.invalidate(inventoryProductsProvider, asReload: true);
          ref.invalidate(salesReportProvider);
          ref.invalidate(saleDetailProvider);
          ref.invalidate(rangeSalesProvider);
        },
      ),
    );

final salesReportProvider = FutureProvider.autoDispose
    .family<SalesReport, SalesPeriod>((ref, period) {
      ref.watch(sessionProvider);
      return ref.watch(salesRepositoryProvider).report(period);
    });

final saleDetailProvider = FutureProvider.autoDispose.family<SaleDetail, int>((
  ref,
  id,
) {
  ref.watch(sessionProvider);
  return ref.watch(salesRepositoryProvider).detail(id);
});

const _salesQuery = '''
  SELECT s.id, s.created_at, s.total, s.discount, s.cash_received,
         u.name AS cashier, r.kind AS reversal,
         COALESCE((SELECT SUM(i.quantity) FROM sale_items i WHERE i.sale_id = s.id), 0) AS quantity
  FROM sales s
  JOIN users u ON u.id = s.user_id
  LEFT JOIN sale_reversals r ON r.sale_id = s.id
''';

class SalesRepository {
  SalesRepository(this._db, this._session, this._onReversal);

  final AppDatabase _db;
  final Session? Function() _session;
  final void Function() _onReversal;

  Session _authorize({bool admin = false}) {
    final session = _session();
    if (session == null ||
        session.mustChangePin ||
        (admin && !session.isAdmin)) {
      throw const SalesException(
        'You do not have access to this sales action.',
      );
    }
    return session;
  }

  void _checkSession(Session session) {
    if (!identical(session, _session())) {
      throw const SalesException('Your session changed.');
    }
  }

  Future<SalesReport> report(SalesPeriod period, {DateTime? now}) async {
    final session = _authorize();
    final report = await _report(period, (now ?? DateTime.now()).toLocal());
    _checkSession(session);
    return report;
  }

  Future<SalesReport> _report(SalesPeriod period, DateTime now) async {
    final allTime = period == SalesPeriod.total;
    final chartPeriod = allTime ? SalesPeriod.monthly : period;
    final current = chartPeriod.start(now);
    final starts = [
      for (var index = -6; index <= 1; index++)
        chartPeriod.offset(current, index),
    ];
    final rows = await _db
        .customSelect(
          '$_salesQuery ${allTime ? '' : 'WHERE s.created_at >= ? AND s.created_at < ?'} '
          'ORDER BY s.created_at DESC, s.id DESC',
          variables: allTime
              ? []
              : [
                  Variable(_utcString(starts.first)),
                  Variable(_utcString(starts.last)),
                ],
        )
        .get();
    final transactions = <SaleTransaction>[];
    final totals = List<int>.filled(7, 0);
    final counts = List<int>.filled(7, 0);
    var total = 0;
    var count = 0;
    final indexes = {
      for (var index = 0; index < 7; index++) starts[index]: index,
    };
    for (final row in rows) {
      final sale = _sale(row);
      final inPeriod = allTime || !sale.createdAt.isBefore(current);
      if (inPeriod) transactions.add(sale);
      if (sale.reversal != null) continue;
      if (inPeriod) {
        total += sale.total;
        count++;
      }
      final index = indexes[chartPeriod.start(sale.createdAt)];
      if (index != null) {
        totals[index] += sale.total;
        counts[index]++;
      }
    }
    return SalesReport(
      period: period,
      transactions: List.unmodifiable(transactions),
      buckets: List.unmodifiable([
        for (var index = 0; index < 7; index++)
          (start: starts[index], total: totals[index], count: counts[index]),
      ]),
      total: total,
      count: count,
    );
  }

  Future<SaleDetail> detail(int id) async {
    final session = _authorize();
    final detail = await _db.transaction(() async {
      final sale = await _find(id);
      final snapshot = await _db
          .customSelect(
            'SELECT receipt_snapshot FROM sales WHERE id = ?',
            variables: [Variable(id)],
          )
          .getSingle();
      final items = await _db
          .customSelect(
            'SELECT product_name, quantity, unit_price FROM sale_items WHERE sale_id = ? ORDER BY id',
            variables: [Variable(id)],
          )
          .get();
      final encoded = snapshot.readNullable<String>('receipt_snapshot');
      if (encoded != null) {
        final receipt = Receipt.decode(encoded)
            .copyWith(voided: sale.reversal == SaleReversal.voided);
        return (sale: sale, receipt: receipt);
      }
      final settings = await _db
          .customSelect(
            'SELECT shop_name, address, receipt_footer, phone, tin, return_policy, '
            'paper_width, receipt_copies, show_cashier, show_customer, '
            'show_barcode, show_disclaimer FROM settings WHERE id = 1',
          )
          .getSingle();
      return (
        sale: sale,
        receipt: Receipt(
          id: sale.id,
          createdAt: sale.createdAt,
          cashier: sale.cashier,
          shopName: settings.read<String>('shop_name'),
          address: settings.read<String>('address'),
          footer: settings.read<String>('receipt_footer'),
          phone: settings.read<String>('phone'),
          tin: settings.read<String>('tin'),
          returnPolicy: settings.read<String>('return_policy'),
          paperWidth: settings.read<int>('paper_width'),
          copies: settings.read<int>('receipt_copies'),
          showCashier: settings.read<int>('show_cashier') == 1,
          showCustomer: settings.read<int>('show_customer') == 1,
          showBarcode: settings.read<int>('show_barcode') == 1,
          showDisclaimer: settings.read<int>('show_disclaimer') == 1,
          items: List.unmodifiable([
            for (final item in items)
              (
                name: item.read<String>('product_name'),
                price: item.read<int>('unit_price'),
                quantity: item.read<int>('quantity'),
              ),
          ]),
          total: sale.total,
          discount: sale.discount,
          cash: sale.cash,
        ),
      );
    });
    _checkSession(session);
    return detail;
  }

  Future<Receipt> receiptForReprint(int id) async {
    final session = _authorize(admin: true);
    final detail = await this.detail(id);
    _checkSession(session);
    if (detail.sale.reversal != null) {
      throw const SalesException('This sale has been reversed.');
    }
    return detail.receipt.copyWith(duplicate: true);
  }

  Future<SaleTransaction> _find(int id) async {
    final row = await _db
        .customSelect('$_salesQuery WHERE s.id = ?', variables: [Variable(id)])
        .getSingleOrNull();
    if (row == null) throw const SalesException('Sale not found.');
    return _sale(row);
  }

  Future<void> reverse(int id, SaleReversal kind, String pin) async {
    final session = _authorize(admin: true);
    await _db.transaction(() async {
      _checkSession(session);
      if (!await verifyAdminPin(_db, pin)) {
        throw const SalesException('Incorrect admin PIN.');
      }
      final sale = await _find(id);
      if (sale.reversal != null) {
        throw const SalesException('This sale has already been reversed.');
      }
      final rows = await _db
          .customSelect(
            'SELECT i.product_id, i.product_name, i.quantity '
            'FROM sale_items i WHERE i.sale_id = ? ORDER BY i.id',
            variables: [Variable(id)],
          )
          .get();
      if (rows.isEmpty) {
        throw const SalesException('This sale has no stock to restore.');
      }
      final stock = StockRepository(_db, _session);
      for (final item in rows) {
        final productId = item.readNullable<int>('product_id');
        final name = item.read<String>('product_name');
        if (productId == null) {
          throw SalesException(
            'Cannot restore $name because its inventory record was deleted.',
          );
        }
        final product = await _db
            .customSelect(
              'SELECT name, stock FROM products WHERE id = ?',
              variables: [Variable(productId)],
            )
            .getSingleOrNull();
        if (product == null) {
          throw SalesException(
            'Cannot restore $name because its inventory record is missing.',
          );
        }
        final previous = product.read<int>('stock');
        final quantity = item.read<int>('quantity');
        if (previous > 0x7fffffffffffffff - quantity) {
          throw SalesException('Stock for $name exceeds the supported limit.');
        }
        await stock.adjust(
          productId: productId,
          name: product.read<String>('name'),
          previous: previous,
          stock: previous + quantity,
          reason: '${kind.label} sale #$id',
        );
      }
      await _db.customStatement(
        'INSERT INTO sale_reversals (sale_id, admin_id, kind) VALUES (?, ?, ?)',
        [id, session.user.id, kind.name],
      );
      _checkSession(session);
    });
    _onReversal();
  }

  Future<Uint8List> exportExcel(SalesPeriod period) async {
    final session = _authorize(admin: true);
    final report = await _report(period, DateTime.now());
    _checkSession(session);
    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Summary');
    final summary = excel['Summary'];
    summary.appendRow([TextCellValue('Period'), TextCellValue(period.label)]);
    summary.appendRow([
      TextCellValue('Net total (PHP)'),
      excelPesos(report.total),
    ]);
    summary.appendRow([
      TextCellValue('Completed transactions'),
      IntCellValue(report.count),
    ]);
    summary.appendRow([]);
    const summaryHeaderRow = 4;
    const summaryFirstDataRow = 5;
    summary.appendRow([
      TextCellValue('Chart period start'),
      TextCellValue('Amount (PHP)'),
      TextCellValue('Completed transactions'),
    ]);
    for (final bucket in report.buckets) {
      summary.appendRow([
        excelLocalDate(bucket.start),
        excelPesos(bucket.total),
        IntCellValue(bucket.count),
      ]);
    }
    final summaryTotalRow = summaryFirstDataRow + report.buckets.length;
    summary.appendRow([
      TextCellValue('TOTAL'),
      excelSum(1, summaryFirstDataRow, summaryTotalRow - 1),
      excelSum(2, summaryFirstDataRow, summaryTotalRow - 1),
    ]);
    formatExcelHeader(summary, summaryHeaderRow, 3);
    boldExcelRow(summary, summaryTotalRow, 3);
    formatExcelColumns(
      summary,
      firstRow: 1,
      rowCount: summaryTotalRow + 1,
      moneyColumns: [1],
      dateColumns: [0],
    );
    final transactions = excel['Transactions'];
    const transactionHeaderRow = 0;
    const transactionFirstRow = 1;
    transactions.appendRow([
      for (final header in [
        'Receipt',
        'Date and time',
        'Cashier',
        'Quantity',
        'Amount (PHP)',
        'Discount (PHP)',
        'Cash (PHP)',
        'Change (PHP)',
        'Status',
      ])
        TextCellValue(header),
    ]);
    for (final sale in report.transactions) {
      transactions.appendRow([
        IntCellValue(sale.id),
        excelLocalDate(sale.createdAt),
        safeExcelText(sale.cashier),
        IntCellValue(sale.quantity),
        excelPesos(sale.total),
        excelPesos(sale.discount),
        excelPesos(sale.cash),
        excelPesos(sale.cash - sale.total),
        TextCellValue(sale.reversal?.label ?? 'Completed'),
      ]);
    }
    final transactionTotalRow =
        transactionFirstRow + report.transactions.length;
    final firstExcelRow = transactionFirstRow + 1;
    transactions.appendRow([
      TextCellValue('TOTAL'),
      null,
      null,
      excelSum(3, transactionFirstRow, transactionTotalRow - 1),
      for (final column in ['E', 'F', 'G', 'H'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"Completed",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
      null,
    ]);
    formatExcelHeader(transactions, transactionHeaderRow, 9);
    boldExcelRow(transactions, transactionTotalRow, 9);
    formatExcelColumns(
      transactions,
      firstRow: transactionFirstRow,
      rowCount: transactionTotalRow + 1,
      moneyColumns: [4, 5, 6, 7],
      dateColumns: [1],
    );
    try {
      return encodeExcel(excel, frozenRows: {1: summaryHeaderRow + 1, 2: 1});
    } on FormatException catch (error) {
      throw SalesException(error.message);
    }
  }
}

SaleTransaction _sale(QueryRow row) {
  final reversal = row.readNullable<String>('reversal');
  return (
    id: row.read<int>('id'),
    createdAt: DateTime.parse("${row.read<String>('created_at')}Z").toLocal(),
    cashier: row.read<String>('cashier'),
    total: row.read<int>('total'),
    discount: row.read<int>('discount'),
    cash: row.read<int>('cash_received'),
    quantity: row.read<int>('quantity'),
    reversal: reversal == null ? null : SaleReversal.values.byName(reversal),
  );
}

String _utcString(DateTime date) => date.toUtc().toString().substring(0, 19);

class SalesException implements Exception {
  const SalesException(this.message);
  final String message;
}
