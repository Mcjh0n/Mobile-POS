import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/db/app_database.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/domain/product.dart';
import '../data/expense_repository.dart';
import '../domain/expense.dart';
import '../../sales/domain/sales_range.dart';

typedef _ExpenseFormResult = ({
  int amount,
  int category,
  String categoryName,
  String note,
  DateTime date,
});

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key, this.range, this.embedded = false});
  final SalesRange? range;
  final bool embedded;
  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  int page = 0;
  SalesRange? selectedRange;
  bool adding = false;
  @override
  void initState() {
    super.initState();
    selectedRange = widget.range;
  }

  @override
  void didUpdateWidget(covariant ExpensesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.range != oldWidget.range) {
      selectedRange = widget.range;
      page = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final range = admin
        ? selectedRange ?? SalesRange(today, today)
        : SalesRange(today, today);
    final start = range.start ?? DateTime(2000);
    final end = range.end;
    final data = ref.watch(
      expensesProvider((start: start, end: end, page: page)),
    );
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(shop),
              actions: [
                IconButton(
                  onPressed: adding ? null : () => _add(context),
                  icon: const Icon(Icons.add),
                  tooltip: 'Add expense',
                ),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(
          expensesProvider((start: start, end: end, page: page)).future,
        ),
        child: ListView(
          padding: posPagePadding(context),
          children: [
            if (admin)
              OutlinedButton.icon(
                onPressed: () => _pickRange(),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  range.start == null
                      ? 'All time through ${MaterialLocalizations.of(context).formatMediumDate(end)}'
                      : range.start == end
                      ? MaterialLocalizations.of(context).formatMediumDate(end)
                      : '${MaterialLocalizations.of(context).formatMediumDate(range.start!)} – ${MaterialLocalizations.of(context).formatMediumDate(end)}',
                ),
              ),
            PosSurface(
              hero: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    start == end
                        ? 'Expenses on ${MaterialLocalizations.of(context).formatMediumDate(end)}'
                        : 'Expenses ${MaterialLocalizations.of(context).formatMediumDate(start)} – ${MaterialLocalizations.of(context).formatMediumDate(end)}',
                  ),
                  data.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => const Text('Could not load expenses.'),
                    data: (p) =>
                        Text(pesos(p.total), style: PosStyle.heroTotal),
                  ),
                  data.maybeWhen(
                    data: (expenses) =>
                        Text(posCount(expenses.count, 'expense')),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PosStyle.gap),
            data.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (p) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final c in p.byCategory)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(child: Text(c.category)),
                          Text(pesos(c.amount)),
                          const SizedBox(width: 8),
                          Text(
                            p.total == 0
                                ? '0%'
                                : '${(c.amount * 100 / p.total).toStringAsFixed(1)}%',
                            style: PosStyle.subtitle,
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 80,
                            child: LinearProgressIndicator(
                              value: p.total == 0 ? 0 : c.amount / p.total,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: PosStyle.gap),
            const Text(
              'Inventory purchases are not expenses. Their cost is counted when the items are sold.',
              style: PosStyle.subtitle,
            ),
            const SizedBox(height: PosStyle.gap),
            data.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => const SizedBox.shrink(),
              data: (p) => Column(
                children: [
                  for (final (index, e) in p.entries.indexed) ...[
                    if (index == 0 ||
                        !DateUtils.isSameDay(e.date, p.entries[index - 1].date))
                      Padding(
                        padding: const EdgeInsets.only(
                          top: PosStyle.small,
                          bottom: PosStyle.ring,
                        ),
                        child: Text(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(e.date),
                          style: PosStyle.cardTitle,
                        ),
                      ),
                    Card(
                      child: ListTile(
                        minTileHeight: PosStyle.target,
                        leading: Icon(_categoryIcon(e.category)),
                        title: Text(e.category),
                        subtitle: Text(
                          [
                            if (e.note.isNotEmpty) e.note,
                            e.enteredBy,
                            TimeOfDay.fromDateTime(e.date).format(context),
                          ].join(' · '),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(pesos(e.amount)),
                            if (e.voided)
                              const Text(
                                'Voided',
                                style: TextStyle(color: PosStyle.error),
                              ),
                          ],
                        ),
                        onTap: admin ? () => _details(context, e) : null,
                      ),
                    ),
                  ],
                  if (p.entries.length >= 30)
                    TextButton(
                      onPressed: () => setState(() => page++),
                      child: const Text('Load more'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: adding ? null : () => _add(context),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
    );
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final value = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in [
              'Today',
              'Yesterday',
              'Last 7 days',
              'This month',
              'All time',
              'Pick date or range',
            ])
              ListTile(
                minTileHeight: 48,
                title: Text(item),
                onTap: () => Navigator.pop(context, item),
              ),
          ],
        ),
      ),
    );
    if (value == null || !mounted) return;
    SalesRange next;
    if (value == 'Yesterday') {
      final day = nextDay(today, -1);
      next = SalesRange(day, day);
    } else if (value == 'Last 7 days') {
      next = SalesRange(nextDay(today, -6), today);
    } else if (value == 'This month') {
      next = SalesRange(DateTime(today.year, today.month), today);
    } else if (value == 'All time') {
      next = SalesRange(null, today);
    } else if (value == 'Pick date or range') {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: today,
        initialDateRange: DateTimeRange(start: today, end: today),
      );
      if (picked == null || !mounted) return;
      next = SalesRange(picked.start, picked.end);
    } else {
      next = SalesRange(today, today);
    }
    setState(() => selectedRange = next);
  }

  Future<void> _add(BuildContext context) async {
    if (adding) return;
    setState(() => adding = true);
    try {
      final repo = ref.read(expenseRepositoryProvider);
      final categories = await repo.categories();
      if (!context.mounted) return;
      final id = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final result = await showPosSheet<_ExpenseFormResult>(
        context: context,
        builder: (context) => _ExpenseForm(
          categories: categories,
          admin: ref.read(sessionProvider)?.isAdmin == true,
        ),
      );
      if (result == null || !context.mounted) return;
      if (result.amount > 1000000) {
        final ok = await showPosDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Confirm expense'),
            content: Text('Is ${pesos(result.amount)} correct?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
      }
      await repo.save(
        amount: result.amount,
        categoryId: result.category,
        note: result.note,
        date: result.date,
        requestId: id,
      );
      if (!context.mounted) return;
      ref.invalidate(expensesProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Expense saved: ${pesos(result.amount)} (${result.categoryName})',
          ),
        ),
      );
    } on ExpenseException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => adding = false);
    }
  }

  Future<void> _details(BuildContext context, ExpenseEntry expense) async {
    await showPosSheet<void>(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(expense.category, style: PosStyle.section),
            Text(expense.note),
            Text(pesos(expense.amount)),
            Text(expense.voided ? 'Voided' : 'Entered by ${expense.enteredBy}'),
            if (expense.voidReason case final reason?) Text('Reason: $reason'),
            if (!expense.voided)
              TextButton(
                onPressed: () => _editExpense(c, expense),
                child: const Text('Edit'),
              ),
            if (!expense.voided)
              TextButton(
                onPressed: () async {
                  final reason = TextEditingController();
                  final value = await showPosDialog<String>(
                    context: c,
                    builder: (d) => StatefulBuilder(
                      builder: (d, refresh) => AlertDialog(
                        title: const Text('Void expense'),
                        content: TextField(
                          controller: reason,
                          maxLength: 200,
                          decoration: const InputDecoration(
                            labelText: 'Reason',
                          ),
                          onChanged: (_) => refresh(() {}),
                        ),
                        actions: [
                          FilledButton(
                            onPressed: reason.text.trim().isEmpty
                                ? null
                                : () => Navigator.pop(d, reason.text),
                            child: const Text('Void'),
                          ),
                        ],
                      ),
                    ),
                  );
                  if (value != null) {
                    await ref
                        .read(expenseRepositoryProvider)
                        .voidExpense(expense.id, value);
                    if (c.mounted) Navigator.pop(c);
                    setState(() => page = 0);
                  }
                },
                child: const Text('Void'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editExpense(BuildContext context, ExpenseEntry expense) async {
    final categories = await ref.read(expenseRepositoryProvider).categories();
    if (!context.mounted) return;
    final result = await showPosSheet<_ExpenseFormResult>(
      context: context,
      builder: (_) =>
          _ExpenseForm(categories: categories, admin: true, existing: expense),
    );
    if (result == null || !context.mounted) return;
    await ref
        .read(expenseRepositoryProvider)
        .edit(
          expense.id,
          amount: result.amount,
          categoryId: result.category,
          note: result.note,
          date: result.date,
        );
    ref.invalidate(expensesProvider);
    if (context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Expense updated.')));
    }
  }
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm({
    required this.categories,
    required this.admin,
    this.existing,
  });
  final List<ExpenseCategory> categories;
  final bool admin;
  final ExpenseEntry? existing;
  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> {
  late List<ExpenseCategory> categories = List.of(widget.categories);
  late final amount = TextEditingController(
    text: widget.existing == null ? '' : pesoInput(widget.existing!.amount),
  );
  late final note = TextEditingController(text: widget.existing?.note ?? '');
  int? category;
  DateTime date = DateTime.now();
  bool saving = false;
  @override
  void initState() {
    super.initState();
    category = widget.existing?.categoryId;
    date = widget.existing?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cents = centavosFromPesoInputSafe(amount.text);
    final valid = cents > 0 && category != null && note.text.length <= 200;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existing == null ? 'Add expense' : 'Edit expense',
              style: PosStyle.section,
            ),
            TextField(
              controller: amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (P)',
                prefixText: 'P ',
              ),
              style: PosStyle.heroTotal,
              onChanged: (_) => setState(() {}),
            ),
            OutlinedButton.icon(
              onPressed: _pickCategory,
              icon: const Icon(Icons.category_outlined),
              label: Text(
                categories.where((c) => c.id == category).firstOrNull?.name ??
                    'Choose category',
              ),
            ),
            TextField(
              controller: note,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.admin)
              TextButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => date = picked);
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  MaterialLocalizations.of(context).formatMediumDate(date),
                ),
              ),
            const Text(
              'Inventory purchases are not expenses. Their cost is counted when sold.',
              style: PosStyle.subtitle,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: valid && !saving
                  ? () {
                      setState(() => saving = true);
                      Navigator.pop(context, (
                        amount: cents,
                        category: category!,
                        categoryName: categories
                            .firstWhere((c) => c.id == category)
                            .name,
                        note: note.text.trim(),
                        date: date,
                      ));
                    }
                  : null,
              child: Text(widget.existing == null ? 'Save' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCategory() async {
    final search = TextEditingController();
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, refresh) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: search,
                  decoration: const InputDecoration(
                    labelText: 'Search categories',
                  ),
                  onChanged: (_) => refresh(() {}),
                ),
              ),
              if (widget.admin)
                TextButton.icon(
                  onPressed: () async {
                    final name = TextEditingController();
                    final value = await showPosDialog<String>(
                      context: sheetContext,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Add expense category'),
                        content: TextField(
                          controller: name,
                          decoration: const InputDecoration(
                            labelText: 'Category name',
                          ),
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, name.text),
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    );
                    if (value != null && sheetContext.mounted) {
                      final id = await ref
                          .read(expenseRepositoryProvider)
                          .addCategory(value);
                      final updatedCategories = await ref
                          .read(expenseRepositoryProvider)
                          .categories();
                      if (!mounted || !sheetContext.mounted) return;
                      setState(() => categories = updatedCategories);
                      Navigator.pop(sheetContext, id);
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add category'),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in categories.where(
                      (c) => c.name.toLowerCase().contains(
                        search.text.toLowerCase(),
                      ),
                    ))
                      ListTile(
                        minTileHeight: 48,
                        title: Text(c.name),
                        onTap: () => Navigator.pop(sheetContext, c.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    search.dispose();
    if (selected != null) setState(() => category = selected);
  }
}

IconData _categoryIcon(String name) => switch (name.toLowerCase()) {
  'rent' => Icons.home_work_outlined,
  'electricity and water' => Icons.bolt_outlined,
  'salary' => Icons.badge_outlined,
  'transportation and fuel' => Icons.local_gas_station_outlined,
  'supplies' => Icons.inventory_2_outlined,
  'repairs' => Icons.build_outlined,
  'load and internet' => Icons.wifi_outlined,
  _ => Icons.receipt_long_outlined,
};

int centavosFromPesoInputSafe(String value) {
  try {
    return centavosFromPesoInput(value);
  } on FormatException {
    return 0;
  }
}
