class ExpenseCategory {
  const ExpenseCategory(this.id, this.name, this.order, this.active);
  final int id, order;
  final String name;
  final bool active;
}

class ExpenseEntry {
  const ExpenseEntry(
    this.id,
    this.date,
    this.amount,
    this.categoryId,
    this.category,
    this.note,
    this.enteredBy,
    this.voided, [
    this.voidReason,
  ]);
  final int id, amount, categoryId;
  final DateTime date;
  final String category, note, enteredBy;
  final bool voided;
  final String? voidReason;
}

class ExpensePage {
  const ExpensePage(
    this.total,
    this.count,
    this.entries, {
    this.byCategory = const [],
  });
  final int total, count;
  final List<ExpenseEntry> entries;
  final List<ExpenseCategoryTotal> byCategory;
}

class ExpenseCategoryTotal {
  const ExpenseCategoryTotal(this.category, this.amount);
  final String category;
  final int amount;
}
