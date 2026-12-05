import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:excel/excel.dart';

import 'package:flutter/widgets.dart' show Locale;

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/audit_log.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../domain/expense.dart';
import '../../../core/utils/excel_utils.dart';
import '../../sales/domain/sales_range.dart';

final expenseRepositoryProvider = Provider(
  (ref) => ExpenseRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
  ),
);
final expensesProvider = FutureProvider.autoDispose
    .family<ExpensePage, ({DateTime start, DateTime end, int page})>((
      ref,
      key,
    ) {
      if (ref.watch(sessionProvider)?.isAdmin != true) {
        throw const ExpenseException('You do not have access.');
      }
      return ref
          .watch(expenseRepositoryProvider)
          .list(start: key.start, end: key.end, page: key.page);
    });
final expenseTotalProvider = FutureProvider.autoDispose
    .family<int, ({DateTime start, DateTime end})>((ref, key) {
      if (ref.watch(sessionProvider)?.isAdmin != true) {
        throw const ExpenseException('You do not have access.');
      }
      return ref
          .watch(expenseRepositoryProvider)
          .total(start: key.start, end: key.end);
    });

final ownExpensesTodayProvider = FutureProvider.autoDispose
    .family<List<ExpenseEntry>, int>((ref, page) {
      ref.watch(sessionProvider);
      return ref.watch(expenseRepositoryProvider).ownToday(page: page);
    });

class ExpenseRepository {
  ExpenseRepository(this._db, this._session);
  final AppDatabase _db;
  final Session? Function() _session;
  Session _allow({bool admin = false}) {
    final s = _session();
    if (s == null ||
        s.mustChangePin ||
        s.mustSaveRecovery ||
        (admin && !s.isAdmin)) {
      throw const ExpenseException('You do not have access.');
    }
    return s;
  }

  void _check(Session s) {
    if (!identical(_session(), s)) {
      throw const ExpenseException('Your session changed.');
    }
  }

  Future<List<ExpenseCategory>> categories() async {
    final s = _allow();
    final rows = await _db
        .customSelect(
          'SELECT id,name,sort_order,is_active FROM expense_categories WHERE is_active=1 ORDER BY sort_order,name',
        )
        .get();
    _check(s);
    return [
      for (final r in rows)
        ExpenseCategory(
          r.read<int>('id'),
          r.read<String>('name'),
          r.read<int>('sort_order'),
          r.read<int>('is_active') == 1,
        ),
    ];
  }

  Future<int> addCategory(String name) async {
    final s = _allow(admin: true);
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 60) {
      throw const ExpenseException('Category name is required.');
    }
    final id = await _db.transaction(() async {
      _check(s);
      final id = await _db.customInsert(
        'INSERT INTO expense_categories(name,sort_order) VALUES (?,(SELECT COALESCE(MAX(sort_order),-1)+1 FROM expense_categories))',
        variables: [Variable(clean)],
      );
      await writeSessionAudit(
        _db,
        s,
        action: 'expense_category_added',
        target: clean,
      );
      return id;
    });
    _check(s);
    return id;
  }

  Future<void> save({
    required int amount,
    required int categoryId,
    required String note,
    required DateTime date,
    required String requestId,
  }) async {
    final s = _allow();
    if (amount <= 0 ||
        note.trim().length > 200 ||
        requestId.trim().isEmpty ||
        requestId.length > 128 ||
        date.isAfter(DateTime.now()) ||
        (!s.isAdmin &&
            _dateOnly(date.toLocal()) != _dateOnly(DateTime.now()))) {
      throw const ExpenseException('Enter a valid expense.');
    }
    await _db.transaction(() async {
      _check(s);
      final category = await _db
          .customSelect(
            'SELECT id FROM expense_categories WHERE id=? AND is_active=1',
            variables: [Variable(categoryId)],
          )
          .getSingleOrNull();
      if (category == null) {
        throw const ExpenseException('Choose an active category.');
      }
      final inserted = await _db.customUpdate(
        'INSERT OR IGNORE INTO expenses(expense_date,amount_centavos,category_id,note,created_by,client_request_id) VALUES (?,?,?,?,?,?)',
        variables: [
          Variable(date.toUtc().toIso8601String()),
          Variable(amount),
          Variable(categoryId),
          Variable(note.trim()),
          Variable(s.user.id),
          Variable(requestId),
        ],
      );
      final r = await _db
          .customSelect(
            'SELECT created_by,amount_centavos,category_id,note,expense_date FROM expenses WHERE client_request_id=?',
            variables: [Variable(requestId)],
          )
          .getSingle();
      if (r.read<int>('created_by') != s.user.id ||
          r.read<int>('amount_centavos') != amount ||
          r.read<int>('category_id') != categoryId ||
          r.read<String>('note') != note.trim() ||
          r.read<String>('expense_date') != date.toUtc().toIso8601String()) {
        throw const ExpenseException('Request ID already used.');
      }
      if (inserted == 1) {
        await writeSessionAudit(
          _db,
          s,
          action: 'expense_added',
          target: 'Expense $requestId',
          details: '$amount centavos, ${note.trim()}',
        );
      }
    });
    _check(s);
  }

  Future<ExpensePage> list({
    required DateTime start,
    required DateTime end,
    int page = 0,
  }) async {
    final s = _allow(admin: true);
    const where = 'expense_date>=? AND expense_date<?';
    final args = _dateArgs(start, end);
    final summary = await _db
        .customSelect(
          'SELECT COALESCE(SUM(amount_centavos),0) total,COUNT(*) count FROM expenses WHERE voided_at IS NULL AND $where',
          variables: args,
        )
        .getSingle();
    final categoryRows = await _db
        .customSelect(
          'SELECT c.name,COALESCE(SUM(e.amount_centavos),0) amount FROM expenses e JOIN expense_categories c ON c.id=e.category_id WHERE e.voided_at IS NULL AND $where GROUP BY c.id ORDER BY amount DESC',
          variables: args,
        )
        .get();
    final entries = await _entries(where, args, page);
    _check(s);
    return ExpensePage(
      summary.read<int>('total'),
      summary.read<int>('count'),
      entries,
      byCategory: [
        for (final r in categoryRows)
          ExpenseCategoryTotal(r.read<String>('name'), r.read<int>('amount')),
      ],
    );
  }

  Future<List<ExpenseEntry>> ownToday({int page = 0}) async {
    final s = _allow();
    final today = _dateOnly(DateTime.now());
    final entries = await _entries(
      'created_at>=? AND created_at<? AND created_by=?',
      [
        Variable(_sqliteTimestamp(today)),
        Variable(_sqliteTimestamp(nextDay(today))),
        Variable(s.user.id),
      ],
      page,
    );
    _check(s);
    return entries;
  }

  String _sqliteTimestamp(DateTime local) =>
      local.toUtc().toString().substring(0, 19);

  List<Variable<Object>> _dateArgs(DateTime start, DateTime end) => [
    Variable(_dateOnly(start).toUtc().toIso8601String()),
    Variable(
      DateTime(end.year, end.month, end.day + 1).toUtc().toIso8601String(),
    ),
  ];

  Future<List<ExpenseEntry>> _entries(
    String where,
    List<Variable<Object>> args,
    int page,
  ) async {
    if (page < 0) throw const ExpenseException('Invalid page.');
    final rows = await _db
        .customSelect(
          'SELECT e.id,e.expense_date,e.amount_centavos,e.category_id,e.note,e.created_by,e.voided_at,e.void_reason,c.name category,u.name entered_by FROM expenses e JOIN expense_categories c ON c.id=e.category_id JOIN users u ON u.id=e.created_by WHERE $where ORDER BY e.expense_date DESC,e.id DESC LIMIT 30 OFFSET ?',
          variables: [...args, Variable(page * 30)],
        )
        .get();
    return [
      for (final r in rows)
        ExpenseEntry(
          r.read<int>('id'),
          DateTime.parse(r.read<String>('expense_date')).toLocal(),
          r.read<int>('amount_centavos'),
          r.read<int>('category_id'),
          r.read<String>('category'),
          r.read<String>('note'),
          r.read<String>('entered_by'),
          r.readNullable<String>('voided_at') != null,
          r.readNullable<String>('void_reason'),
        ),
    ];
  }

  Future<void> edit(
    int id, {
    required int amount,
    required int categoryId,
    required String note,
    required DateTime date,
  }) async {
    final s = _allow(admin: true);
    if (amount <= 0 ||
        note.trim().length > 200 ||
        date.isAfter(DateTime.now())) {
      throw const ExpenseException('Enter valid details.');
    }
    await _db.transaction(() async {
      _check(s);
      final old = await _db
          .customSelect(
            'SELECT * FROM expenses WHERE id=? AND voided_at IS NULL',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (old == null) {
        throw const ExpenseException('Expense unavailable.');
      }
      final category = await _db
          .customSelect(
            'SELECT id FROM expense_categories WHERE id=? AND is_active=1',
            variables: [Variable(categoryId)],
          )
          .getSingleOrNull();
      if (category == null) {
        throw const ExpenseException('Choose an active category.');
      }
      await _db.customStatement(
        'UPDATE expenses SET amount_centavos=?,category_id=?,note=?,expense_date=? WHERE id=?',
        [amount, categoryId, note.trim(), date.toUtc().toIso8601String(), id],
      );
      await writeSessionAudit(
        _db,
        s,
        action: 'expense_edited',
        target: 'Expense $id',
        details:
            '${old.read<int>('amount_centavos')}→$amount; ${old.read<int>('category_id')}→$categoryId; ${old.read<String>('note')}→${note.trim()}; ${old.read<String>('expense_date')}→${date.toUtc().toIso8601String()}',
      );
    });
    _check(s);
  }

  Future<void> voidExpense(int id, String reason) async {
    final s = _allow(admin: true);
    if (reason.trim().isEmpty || reason.length > 200) {
      throw const ExpenseException('Enter a void reason.');
    }
    await _db.transaction(() async {
      _check(s);
      final count = await _db.customUpdate(
        'UPDATE expenses SET voided_at=?,voided_by=?,void_reason=? WHERE id=? AND voided_at IS NULL',
        variables: [
          Variable(DateTime.now().toUtc().toIso8601String()),
          Variable(s.user.id),
          Variable(reason.trim()),
          Variable(id),
        ],
      );
      if (count != 1) {
        throw const ExpenseException('Expense unavailable.');
      }
      await writeSessionAudit(
        _db,
        s,
        action: 'expense_voided',
        target: 'Expense $id',
        details: reason.trim(),
      );
    });
    _check(s);
  }

  Future<int> total({required DateTime start, required DateTime end}) async {
    final s = _allow(admin: true);
    final r = await _db
        .customSelect(
          'SELECT COALESCE(SUM(amount_centavos),0) total FROM expenses WHERE voided_at IS NULL AND expense_date>=? AND expense_date<?',
          variables: [
            Variable(start.toUtc().toIso8601String()),
            Variable(
              end.add(const Duration(days: 1)).toUtc().toIso8601String(),
            ),
          ],
        )
        .getSingle();
    _check(s);
    return r.read<int>('total');
  }

  Future<Uint8List> export(
    SalesRange range, {
    String languageCode = 'en',
  }) async {
    final text = lookupAppLocalizations(
      Locale(languageCode == 'fil' ? 'fil' : 'en'),
    );
    final s = _allow(admin: true);
    final rows = await _db
        .customSelect(
          'SELECT e.expense_date,c.name category,e.note,e.amount_centavos,u.name entered_by,CASE WHEN e.voided_at IS NULL THEN \'Paid\' ELSE \'Voided\' END status FROM expenses e JOIN expense_categories c ON c.id=e.category_id JOIN users u ON u.id=e.created_by WHERE e.expense_date>=? AND e.expense_date<? ORDER BY e.expense_date,e.id',
          variables: [
            Variable((range.start ?? DateTime(2000)).toUtc().toIso8601String()),
            Variable(range.endExclusive.toUtc().toIso8601String()),
          ],
        )
        .get();
    _check(s);
    final book = Excel.createExcel();
    book.rename('Sheet1', text.salesExpenses);
    final sheet = book[text.salesExpenses];
    sheet.appendRow([
      TextCellValue(text.expenseDate),
      TextCellValue(text.commonCategory),
      TextCellValue(text.inventoryNote),
      TextCellValue(text.expenseExportAmount),
      TextCellValue(text.expenseExportEnteredBy),
      TextCellValue(text.expenseExportStatus),
    ]);
    for (final row in rows) {
      sheet.appendRow([
        excelLocalDate(
          DateTime.parse(row.read<String>('expense_date')).toLocal(),
        ),
        safeExcelText(row.read<String>('category')),
        safeExcelText(row.read<String>('note')),
        excelPesos(row.read<int>('amount_centavos')),
        safeExcelText(row.read<String>('entered_by')),
        TextCellValue(
          row.read<String>('status') == 'Paid'
              ? text.salesExportPaid
              : text.salesExportVoided,
        ),
      ]);
    }
    final last = sheet.maxRows;
    sheet.appendRow([
      TextCellValue(text.receiptTotal),
      null,
      null,
      rows.isEmpty
          ? FormulaCellValue('SUM(0)')
          : FormulaCellValue(
              'SUMIF(F2:F$last,"${text.salesExportPaid}",D2:D$last)',
            ),
      null,
      null,
    ]);
    formatExcelHeader(sheet, 0, 6);
    boldExcelRow(sheet, last, 6);
    formatExcelColumns(
      sheet,
      firstRow: 1,
      rowCount: last + 1,
      moneyColumns: [3],
      dateColumns: [0],
    );
    await writeSessionAudit(
      _db,
      s,
      action: 'excel_export',
      target: 'Expenses',
      details:
          '${isoDay(range.start ?? DateTime(2000))} to ${isoDay(range.end)}',
    );
    return Uint8List.fromList(book.encode()!);
  }
}

class ExpenseException implements Exception {
  const ExpenseException(this.message);
  final String message;
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
