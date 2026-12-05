import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show Locale;

import '../../../core/auth/admin_pin.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/stock_repository.dart';
import '../../../core/utils/excel_utils.dart';
import '../../../l10n/generated/app_localizations.dart';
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
          invalidateInventoryValue(ref.container);
          ref.invalidate(salesReportProvider);
          ref.invalidate(saleDetailProvider);
          ref.invalidate(rangeSalesProvider);
          ref.invalidate(cashierSalesProvider);
        },
      ),
    );

final salesReportProvider = FutureProvider.autoDispose
    .family<SalesReport, SalesPeriod>((ref, period) {
      _requireSalesReportAccess(ref.watch(sessionProvider));
      return ref.watch(salesRepositoryProvider).report(period);
    });

final saleDetailProvider = FutureProvider.autoDispose.family<SaleDetail, int>((
  ref,
  id,
) {
  ref.watch(sessionProvider);
  return ref.watch(salesRepositoryProvider).detail(id);
});

void _requireSalesReportAccess(Session? session) {
  if (session?.isAdmin != true) {
    throw const SalesException('Only an administrator can view sales reports.');
  }
}

const _salesQuery = '''
  SELECT s.id, s.created_at, s.total, s.discount, s.cash_received,
         u.name AS cashier, r.kind AS reversal,
         COALESCE((SELECT SUM(i.discount_centavos) FROM sale_items i WHERE i.sale_id = s.id),0) AS item_discount,
         COALESCE((SELECT SUM(i.quantity * i.unit_price) FROM sale_items i WHERE i.sale_id = s.id),0) AS gross,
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
        session.mustSaveRecovery ||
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
    final session = _authorize(admin: true);
    final report = await _report(
      period,
      (now ?? DateTime.now()).toLocal(),
      admin: session.isAdmin,
    );
    _checkSession(session);
    return report;
  }

  Future<SalesReport> _report(
    SalesPeriod period,
    DateTime now, {
    required bool admin,
  }) async {
    final allTime = period == SalesPeriod.total;
    final chartPeriod = allTime ? SalesPeriod.monthly : period;
    final current = chartPeriod.start(now);
    final currentEnd = chartPeriod.offset(current, 1);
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
    final queryStart = allTime ? null : current;
    final queryEnd = allTime ? null : currentEnd;
    final filter = allTime ? '1 = 1' : 's.created_at >= ? AND s.created_at < ?';
    final filterArgs = allTime
        ? <Variable<Object>>[]
        : <Variable<Object>>[
            Variable(_utcString(queryStart!)),
            Variable(_utcString(queryEnd!)),
          ];
    for (final row in rows) {
      final sale = _sale(row);
      final inPeriod =
          allTime ||
          (!sale.createdAt.isBefore(current) &&
              sale.createdAt.isBefore(currentEnd));
      if (inPeriod) transactions.add(sale);
    }

    final costJoin = admin
        ? '''LEFT JOIN (
          SELECT sale_id, SUM(quantity) AS quantity,
            SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS cost,
            SUM(CASE WHEN unit_cost IS NULL OR unit_cost = 0 THEN quantity ELSE 0 END) AS no_cost_items,
            SUM(CASE WHEN is_cost_estimated = 1 AND unit_cost > 0 THEN quantity ELSE 0 END) AS estimated_items
          FROM sale_items GROUP BY sale_id
        ) c ON c.sale_id = s.id'''
        : '';
    final summary = await _db
        .customSelect(
          'SELECT COUNT(*) AS count, COALESCE(SUM(s.total), 0) AS total '
          '${admin ? ', COALESCE(SUM(c.cost), 0) AS cost, COALESCE(SUM(s.total - COALESCE(c.cost, 0)), 0) AS profit, COALESCE(SUM(c.no_cost_items), 0) AS no_cost_items, COALESCE(SUM(c.estimated_items), 0) AS estimated_items' : ''} '
          'FROM sales s LEFT JOIN sale_reversals r ON r.sale_id = s.id $costJoin '
          'WHERE r.sale_id IS NULL AND $filter',
          variables: filterArgs,
        )
        .getSingle();
    final caseSql = [
      for (var index = 0; index < 7; index++)
        'WHEN s.created_at >= ? AND s.created_at < ? THEN $index',
    ].join(' ');
    final bucketArgs = <Variable<Object>>[];
    for (var index = 0; index < 7; index++) {
      bucketArgs
        ..add(Variable(_utcString(starts[index])))
        ..add(Variable(_utcString(starts[index + 1])));
    }
    final bucketCostJoin = admin
        ? 'LEFT JOIN (SELECT sale_id, SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS cost FROM sale_items GROUP BY sale_id) c ON c.sale_id = s.id'
        : '';
    final bucketRows = await _db
        .customSelect(
          'SELECT CASE $caseSql ELSE -1 END AS bucket_index, '
          'COALESCE(SUM(s.total), 0) AS total, COUNT(*) AS count '
          '${admin ? ', COALESCE(SUM(c.cost), 0) AS cost, COALESCE(SUM(s.total - COALESCE(c.cost, 0)), 0) AS profit' : ''} '
          'FROM sales s LEFT JOIN sale_reversals r ON r.sale_id = s.id $bucketCostJoin '
          'WHERE r.sale_id IS NULL AND s.created_at >= ? AND s.created_at < ? '
          'GROUP BY bucket_index',
          variables: [
            ...bucketArgs,
            Variable(_utcString(starts.first)),
            Variable(_utcString(starts.last)),
          ],
        )
        .get();
    final totals = List<int>.filled(7, 0);
    final counts = List<int>.filled(7, 0);
    final profits = List<int>.filled(7, 0);
    final costs = List<int>.filled(7, 0);
    for (final row in bucketRows) {
      final index = row.read<int>('bucket_index');
      if (index < 0 || index >= 7) continue;
      totals[index] = row.read<int>('total');
      counts[index] = row.read<int>('count');
      if (admin) {
        costs[index] = row.read<int>('cost');
        profits[index] = row.read<int>('profit');
      }
    }
    final adminTransactions = <int, AdminSaleProfit>{};
    if (admin) {
      final saleRows = await _db
          .customSelect(
            'SELECT s.id, s.total, COALESCE(c.cost, 0) AS cost, '
            'COALESCE(c.no_cost_items, 0) AS no_cost_items '
            'FROM sales s LEFT JOIN sale_reversals r ON r.sale_id = s.id '
            'LEFT JOIN (SELECT sale_id, '
            'SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END) AS cost, '
            'SUM(CASE WHEN unit_cost IS NULL OR unit_cost = 0 THEN quantity ELSE 0 END) AS no_cost_items '
            'FROM sale_items GROUP BY sale_id) c ON c.sale_id = s.id '
            'WHERE r.sale_id IS NULL AND $filter',
            variables: filterArgs,
          )
          .get();
      for (final row in saleRows) {
        final cost = row.read<int>('cost');
        adminTransactions[row.read<int>('id')] = AdminSaleProfit(
          cost: cost,
          profit: row.read<int>('total') - cost,
          noCostItems: row.read<int>('no_cost_items'),
        );
      }
    }
    return SalesReport(
      period: period,
      transactions: List.unmodifiable(transactions),
      buckets: List.unmodifiable([
        for (var index = 0; index < 7; index++)
          (start: starts[index], total: totals[index], count: counts[index]),
      ]),
      total: summary.read<int>('total'),
      count: summary.read<int>('count'),
      adminProfit: admin
          ? AdminProfitSummary(
              cost: summary.read<int>('cost'),
              profit: summary.read<int>('profit'),
              noCostItems: summary.read<int>('no_cost_items'),
              estimatedItems: summary.read<int>('estimated_items'),
              transactions: adminTransactions,
              buckets: [
                for (var index = 0; index < 7; index++)
                  (
                    start: starts[index],
                    cost: costs[index],
                    profit: profits[index],
                  ),
              ],
            )
          : null,
    );
  }

  Future<SaleDetail> detail(int id) async {
    final session = _authorize();
    final detail = await _db.transaction(() async {
      final sale = await _find(id, session);
      AdminSaleProfit? adminProfit;
      if (session.isAdmin && sale.reversal == null) {
        final cost = await _db
            .customSelect(
              'SELECT COALESCE(SUM(CASE WHEN unit_cost > 0 THEN unit_cost * quantity ELSE 0 END), 0) AS cost, '
              'COALESCE(SUM(CASE WHEN unit_cost IS NULL OR unit_cost = 0 THEN quantity ELSE 0 END), 0) AS no_cost_items '
              'FROM sale_items WHERE sale_id = ?',
              variables: [Variable(id)],
            )
            .getSingle();
        final amount = cost.read<int>('cost');
        adminProfit = AdminSaleProfit(
          cost: amount,
          profit: sale.total - amount,
          noCostItems: cost.read<int>('no_cost_items'),
        );
      }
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
        return (sale: sale, receipt: receipt, adminProfit: adminProfit);
      }
      final settings = await _db
          .customSelect(
            'SELECT shop_name, address, receipt_footer, phone, tin, return_policy, '
            'paper_width, receipt_copies, show_cashier, show_customer, '
            'show_barcode, show_disclaimer, language_code FROM settings WHERE id = 1',
          )
          .getSingle();
      return (
        sale: sale,
        adminProfit: adminProfit,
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
          languageCode: settings.read<String>('language_code') == 'fil'
              ? 'fil'
              : 'en',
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
    final session = _authorize();
    final detail = await this.detail(id);
    _checkSession(session);
    if (detail.sale.reversal != null) {
      throw const SalesException('This sale has been reversed.');
    }
    await writeSessionAudit(
      _db,
      session,
      action: 'receipt_reprinted',
      target: 'Receipt #$id',
    );
    _checkSession(session);
    return detail.receipt.copyWith(duplicate: true);
  }

  Future<SaleTransaction> _find(int id, Session session) async {
    final (filter, args) = _cashierWindow(
      SalesRange(null, localDay(DateTime.now())),
    );
    final row = await _db
        .customSelect(
          '$_salesQuery WHERE s.id = ? ${session.isAdmin ? '' : 'AND $filter'}',
          variables: [Variable(id), if (!session.isAdmin) ...args],
        )
        .getSingleOrNull();
    if (row == null) throw const SalesException('Sale not found.');
    return _sale(row);
  }

  Future<void> reverse(int id, SaleReversal kind, String pin) async {
    final session = _authorize(admin: kind != SaleReversal.voided);
    await _find(id, session);
    final approval = await verifyAdminPin(_db, pin);
    if (!approval.accepted) {
      throw SalesException(approval.message ?? 'Incorrect admin PIN.');
    }
    await _db.transaction(() async {
      _checkSession(session);
      final sale = await _find(id, session);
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
      final approver = session.isAdmin
          ? session
          : Session(
              user: LoginUser(
                approval.approverId!,
                (await _db
                        .customSelect(
                          'SELECT name FROM users WHERE id = ?',
                          variables: [Variable(approval.approverId!)],
                        )
                        .getSingle())
                    .read<String>('name'),
              ),
              role: UserRole.admin,
              mustChangePin: false,
            );
      final stock = StockRepository(_db, () {
        _checkSession(session);
        return approver;
      });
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
        [id, approval.approverId, kind.name],
      );
      await writeSessionAudit(
        _db,
        session,
        action: kind == SaleReversal.voided ? 'sale_voided' : 'sale_refunded',
        target: 'Receipt #$id',
      );
      _checkSession(session);
    });
    _onReversal();
  }

  Future<Uint8List> exportExcel(
    SalesPeriod period, {
    String languageCode = 'en',
  }) async {
    final l10n = lookupAppLocalizations(Locale(languageCode));
    final session = _authorize(admin: true);
    final report = await _report(period, DateTime.now(), admin: true);
    _checkSession(session);
    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Summary');
    final summary = excel['Summary'];
    summary.appendRow([
      TextCellValue(l10n.salesExportPeriod),
      TextCellValue(_salesPeriodExportLabel(l10n, period)),
    ]);
    summary.appendRow([
      TextCellValue(l10n.salesExportNetTotal),
      excelPesos(report.total),
    ]);
    final profit = report.adminProfit!;
    summary.appendRow([
      TextCellValue(l10n.salesExportEstimatedProfit),
      TextCellValue(l10n.salesExportProfitNote),
    ]);
    summary.appendRow([
      TextCellValue(l10n.salesExportEstimatedCost),
      excelPesos(profit.cost),
    ]);
    summary.appendRow([
      TextCellValue(l10n.salesExportEstimatedProfitPhp),
      excelPesos(profit.profit),
    ]);
    summary.appendRow([
      TextCellValue(l10n.salesExportMargin),
      DoubleCellValue(report.total == 0 ? 0 : profit.profit / report.total),
    ]);
    summary.appendRow([
      TextCellValue(l10n.salesExportCompletedTransactions),
      IntCellValue(report.count),
    ]);
    final today = localDay(DateTime.now());
    final periodStart = period == SalesPeriod.total
        ? DateTime(2000)
        : period.start(today);
    final expenseRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(amount_centavos),0) total FROM expenses '
          'WHERE voided_at IS NULL AND expense_date>=? AND expense_date<?',
          variables: [
            Variable(periodStart.toUtc().toIso8601String()),
            Variable(nextDay(today).toUtc().toIso8601String()),
          ],
        )
        .getSingle();
    final expenseTotal = expenseRow.read<int>('total');
    summary.appendRow([
      TextCellValue(l10n.salesExportExpenses),
      excelPesos(expenseTotal),
    ]);
    summary.appendRow([
      TextCellValue(l10n.salesExportNetAfterExpenses),
      excelPesos(profit.profit - expenseTotal),
    ]);
    summary.appendRow([]);
    const summaryHeaderRow = 9;
    const summaryFirstDataRow = 10;
    summary.appendRow([
      TextCellValue(l10n.salesExportChartPeriodStart),
      TextCellValue(l10n.salesExportAmount),
      TextCellValue(l10n.salesExportCompletedTransactions),
      TextCellValue(l10n.salesExportCost),
      TextCellValue(l10n.salesExportProfit),
      TextCellValue(l10n.salesExportMargin),
    ]);
    for (final (index, bucket) in report.buckets.indexed) {
      final bucketProfit = profit.buckets[index];
      summary.appendRow([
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
    final summaryTotalRow = summaryFirstDataRow + report.buckets.length;
    summary.appendRow([
      TextCellValue(l10n.exportTotal),
      excelSum(1, summaryFirstDataRow, summaryTotalRow - 1),
      excelSum(2, summaryFirstDataRow, summaryTotalRow - 1),
      excelSum(3, summaryFirstDataRow, summaryTotalRow - 1),
      excelSum(4, summaryFirstDataRow, summaryTotalRow - 1),
      FormulaCellValue(
        'IFERROR(E${summaryTotalRow + 1}/B${summaryTotalRow + 1},0)',
      ),
    ]);
    formatExcelHeader(summary, summaryHeaderRow, 6);
    boldExcelRow(summary, summaryTotalRow, 6);
    formatExcelColumns(
      summary,
      firstRow: 1,
      rowCount: summaryTotalRow + 1,
      moneyColumns: [1, 3, 4],
      percentColumns: [5],
      dateColumns: [0],
    );
    formatExcelCell(summary, 5, 1, excelPercentStyle.numberFormat);
    final transactions = excel['Transactions'];
    const transactionHeaderRow = 0;
    const transactionFirstRow = 1;
    transactions.appendRow([
      for (final header in [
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
        TextCellValue(switch (sale.reversal) {
          SaleReversal.refunded => l10n.salesExportRefunded,
          SaleReversal.voided => l10n.salesExportVoided,
          null => l10n.salesExportCompleted,
        }),
        excelPesos(profit.transactions[sale.id]?.cost ?? 0),
        excelPesos(profit.transactions[sale.id]?.profit ?? 0),
        DoubleCellValue(
          sale.total == 0
              ? 0
              : (profit.transactions[sale.id]?.profit ?? 0) / sale.total,
        ),
        excelPesos(sale.gross),
        excelPesos(sale.itemDiscount),
        excelPesos(sale.total),
      ]);
    }
    final transactionTotalRow =
        transactionFirstRow + report.transactions.length;
    final firstExcelRow = transactionFirstRow + 1;
    transactions.appendRow([
      TextCellValue(l10n.exportTotal),
      null,
      null,
      for (final column in ['D', 'E', 'F', 'G', 'H'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"${l10n.salesExportCompleted}",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
      null,
      for (final column in ['J', 'K'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"Completed",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
      FormulaCellValue(
        'IFERROR(K${transactionTotalRow + 1}/E${transactionTotalRow + 1},0)',
      ),
      for (final column in ['M', 'N', 'O'])
        report.transactions.isEmpty
            ? FormulaCellValue('SUM(0)')
            : FormulaCellValue(
                'SUMIF(I$firstExcelRow:I$transactionTotalRow,"Completed",$column$firstExcelRow:$column$transactionTotalRow)',
              ),
    ]);
    formatExcelHeader(transactions, transactionHeaderRow, 15);
    boldExcelRow(transactions, transactionTotalRow, 15);
    formatExcelColumns(
      transactions,
      firstRow: transactionFirstRow,
      rowCount: transactionTotalRow + 1,
      moneyColumns: [4, 5, 6, 7, 9, 10, 12, 13, 14],
      percentColumns: [11],
      dateColumns: [1],
    );
    try {
      final bytes = encodeExcel(
        excel,
        frozenRows: {1: summaryHeaderRow + 1, 2: 1},
      );
      await writeSessionAudit(
        _db,
        session,
        action: 'excel_export',
        target: 'Sales',
        details: period.label,
      );
      return bytes;
    } on FormatException catch (error) {
      throw SalesException(error.message);
    }
  }
}

String _salesPeriodExportLabel(AppLocalizations l10n, SalesPeriod period) =>
    switch (period) {
      SalesPeriod.daily => l10n.salesExportPeriodDaily,
      SalesPeriod.weekly => l10n.salesExportPeriodWeekly,
      SalesPeriod.monthly => l10n.salesExportPeriodMonthly,
      SalesPeriod.total => l10n.salesExportPeriodTotal,
    };

SaleTransaction _sale(QueryRow row) {
  final reversal = row.readNullable<String>('reversal');
  return (
    id: row.read<int>('id'),
    createdAt: DateTime.parse("${row.read<String>('created_at')}Z").toLocal(),
    cashier: row.read<String>('cashier'),
    total: row.read<int>('total'),
    discount: row.read<int>('discount'),
    gross: row.read<int>('gross'),
    itemDiscount: row.read<int>('item_discount'),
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
