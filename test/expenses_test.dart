import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/expenses/data/expense_repository.dart';
import 'package:pos_mobile/features/sales/domain/sales_range.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'expenses are idempotent and cashier data is scoped to their account',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        "INSERT INTO users(name,role,pin_hash,must_change_pin) SELECT 'Cashier','cashier',pin_hash,0 FROM users WHERE id=1",
      );
      const admin = Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      const cashier = Session(
        user: LoginUser(2, 'Cashier'),
        role: UserRole.cashier,
        mustChangePin: false,
      );
      var current = cashier;
      final repo = ExpenseRepository(db, () => current);
      final categories = await repo.categories();
      final today = DateTime.now();
      await repo.save(
        amount: 15000,
        categoryId: categories.first.id,
        note: 'ice',
        date: today,
        requestId: 'request-1',
      );
      await repo.save(
        amount: 15000,
        categoryId: categories.first.id,
        note: 'ice',
        date: today,
        requestId: 'request-1',
      );
      await expectLater(
        repo.save(
          amount: 15100,
          categoryId: categories.first.id,
          note: 'ice',
          date: today,
          requestId: 'request-1',
        ),
        throwsA(isA<ExpenseException>()),
      );
      await expectLater(
        repo.addCategory('Cashier category'),
        throwsA(isA<ExpenseException>()),
      );
      await expectLater(
        repo.save(
          amount: 0,
          categoryId: categories.first.id,
          note: '',
          date: today,
          requestId: 'request-zero',
        ),
        throwsA(isA<ExpenseException>()),
      );
      await expectLater(
        repo.save(
          amount: 100,
          categoryId: categories.first.id,
          note: 'backdated',
          date: DateTime(
            today.year,
            today.month,
            today.day,
          ).subtract(const Duration(days: 1)),
          requestId: 'request-backdated',
        ),
        throwsA(isA<ExpenseException>()),
      );
      expect(
        (await repo.list(
          start: DateTime(2000),
          end: DateTime(
            today.year,
            today.month,
            today.day,
          ).subtract(const Duration(days: 1)),
        )).total,
        15000,
      );
      await expectLater(
        repo.edit(
          1,
          amount: 200,
          categoryId: categories.first.id,
          note: 'blocked',
          date: today,
        ),
        throwsA(isA<ExpenseException>()),
      );
      await expectLater(
        repo.voidExpense(1, 'blocked'),
        throwsA(isA<ExpenseException>()),
      );
      current = admin;
      final adminRepo = ExpenseRepository(db, () => current);
      final categoryId = await adminRepo.addCategory('Ice');
      expect(
        (await adminRepo.categories()).any(
          (category) => category.id == categoryId,
        ),
        isTrue,
      );
      await adminRepo.save(
        amount: 5000,
        categoryId: categories.first.id,
        note: 'yesterday charge',
        date: DateTime(
          today.year,
          today.month,
          today.day,
        ).subtract(const Duration(days: 1)),
        requestId: 'request-old',
      );
      await adminRepo.edit(
        2,
        amount: 6000,
        categoryId: categoryId,
        note: 'yesterday adjusted',
        date: DateTime(
          today.year,
          today.month,
          today.day,
        ).subtract(const Duration(days: 1)),
      );
      current = cashier;
      final cashierView = await repo.list(start: DateTime(2000), end: today);
      expect(cashierView.entries.map((expense) => expense.note), ['ice']);
      current = admin;
      await expectLater(
        adminRepo.save(
          amount: 100,
          categoryId: categories.first.id,
          note: 'future',
          date: DateTime.now().add(const Duration(days: 1)),
          requestId: 'request-future',
        ),
        throwsA(isA<ExpenseException>()),
      );
      final all = await adminRepo.list(
        start: DateTime(
          today.year,
          today.month,
          today.day,
        ).subtract(const Duration(days: 1)),
        end: today,
      );
      expect(all.count, 2);
      expect(
        all.byCategory.fold<int>(0, (sum, row) => sum + row.amount),
        21000,
      );
      final excel = Excel.decodeBytes(
        await adminRepo.export(
          SalesRange(
            DateTime(
              today.year,
              today.month,
              today.day,
            ).subtract(const Duration(days: 1)),
            today,
          ),
        ),
      );
      expect(
        excel['Expenses'].rows.first[3]?.value,
        TextCellValue('Amount (PHP)'),
      );
      final spreadsheetTotal = excel['Expenses'].rows
          .skip(1)
          .take(2)
          .fold<int>(
            0,
            (sum, row) =>
                sum +
                switch (row[3]?.value) {
                  DoubleCellValue(:final value) => (value * 100).round(),
                  IntCellValue(:final value) => value * 100,
                  _ => 0,
                },
          );
      expect(spreadsheetTotal, all.total);
      expect(excel['Expenses'].rows.last[3]?.value, isA<FormulaCellValue>());
      await adminRepo.voidExpense(
        all.entries
            .firstWhere((expense) => expense.note == 'yesterday adjusted')
            .id,
        'Entered in error',
      );
      expect(
        (await adminRepo.list(
          start: DateTime(
            today.year,
            today.month,
            today.day,
          ).subtract(const Duration(days: 1)),
          end: today,
        )).total,
        15000,
      );
      expect(
        (await adminRepo.list(
          start: DateTime(
            today.year,
            today.month,
            today.day,
          ).subtract(const Duration(days: 1)),
          end: today,
        )).entries.any((expense) => expense.voided),
        isTrue,
      );
      final auditActions = await db
          .customSelect(
            "SELECT action FROM audit_logs WHERE action LIKE 'expense_%' ORDER BY id",
          )
          .get();
      expect(
        auditActions.map((row) => row.read<String>('action')),
        containsAll([
          'expense_added',
          'expense_category_added',
          'expense_edited',
          'expense_voided',
        ]),
      );
    },
  );
}
