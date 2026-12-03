import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/domain/product.dart';
import '../data/expense_repository.dart';
import '../domain/expense.dart';
import '../../sales/domain/sales_range.dart';
import '../../sales/presentation/sales_period_picker.dart';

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
    final reportProvider = expensesProvider((
      start: start,
      end: end,
      page: page,
    ));
    final ownProvider = ownExpensesTodayProvider(page);
    final data = admin
        ? ref.watch(reportProvider)
        : ref
              .watch(ownProvider)
              .whenData((entries) => ExpensePage(0, 0, entries));
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final knownEmpty = data.maybeWhen(
      data: (p) => p.entries.isEmpty,
      orElse: () => false,
    );
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Expenses'),
                  Text(
                    shop,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PosStyle.body.copyWith(
                      fontSize: 14,
                      color: PosStyle.secondary,
                    ),
                  ),
                ],
              ),
            ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.refresh(admin ? reportProvider.future : ownProvider.future),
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
            if (admin) const SizedBox(height: PosStyle.inset),
            if (admin)
              PosSurface(
                hero: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      range.start == null
                          ? 'Expenses through ${MaterialLocalizations.of(context).formatMediumDate(end)}'
                          : range.start == end
                          ? 'Expenses on ${MaterialLocalizations.of(context).formatMediumDate(end)}'
                          : 'Expenses ${MaterialLocalizations.of(context).formatMediumDate(range.start!)} – ${MaterialLocalizations.of(context).formatMediumDate(end)}',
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
              loading: () => const PosSkeleton(),
              error: (_, _) => const PosState(
                'Could not load expenses.',
                Icons.error_outline,
              ),
              data: (p) => p.entries.isEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const PosState(
                          'No expenses yet',
                          Icons.receipt_long_outlined,
                        ),
                        FilledButton.icon(
                          onPressed: adding ? null : () => _add(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Add expense'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final c in p.byCategory)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: PosStyle.small,
                            ),
                            child: Row(
                              children: [
                                Expanded(child: Text(c.category)),
                                Text(pesos(c.amount)),
                                const SizedBox(width: PosStyle.small),
                                Text(
                                  p.total == 0
                                      ? '0%'
                                      : '${(c.amount * 100 / p.total).toStringAsFixed(1)}%',
                                  style: PosStyle.subtitle,
                                ),
                                const SizedBox(width: PosStyle.small),
                                SizedBox(
                                  width: 80,
                                  child: LinearProgressIndicator(
                                    value: p.total == 0
                                        ? 0
                                        : c.amount / p.total,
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
                        for (final (index, e) in p.entries.indexed) ...[
                          if (index == 0 ||
                              !DateUtils.isSameDay(
                                e.date,
                                p.entries[index - 1].date,
                              ))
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
                                  TimeOfDay.fromDateTime(e.date)
                                      .format(context),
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
      floatingActionButton: knownEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: adding ? null : () => _add(context),
              icon: const Icon(Icons.add),
              label: const Text('Add expense'),
            ),
    );
  }

  Future<void> _pickRange() async {
    final selection = await showSalesPeriodPicker(
      context: context,
      current:
          selectedRange ??
          SalesRange(
            DateUtils.dateOnly(DateTime.now()),
            DateUtils.dateOnly(DateTime.now()),
          ),
    );
    if (selection != null && mounted) {
      setState(() {
        selectedRange = selection.range;
        page = 0;
      });
    }
  }

  Future<void> _add(BuildContext context) async {
    if (adding) return;
    final pageContext = this.context;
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
        await Future<void>.delayed(PosStyle.transition);
        if (!context.mounted) return;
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
      ref.invalidate(ownExpensesTodayProvider);
      ref.invalidate(expenseTotalProvider);
      _postMessage(
        pageContext,
        'Expense saved: ${pesos(result.amount)} (${result.categoryName})',
      );
    } on ExpenseException catch (error) {
      _postMessage(pageContext, error.message);
    } finally {
      if (mounted) setState(() => adding = false);
    }
  }

  void _postMessage(BuildContext pageContext, String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !pageContext.mounted) return;
      ScaffoldMessenger.maybeOf(pageContext)?.showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    });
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
                  var reason = '';
                  final value = await showPosDialog<String>(
                    context: c,
                    builder: (d) => StatefulBuilder(
                      builder: (d, refresh) => AlertDialog(
                        title: const Text('Void expense'),
                        content: TextField(
                          maxLength: 200,
                          decoration: const InputDecoration(
                            labelText: 'Reason',
                          ),
                          onChanged: (value) {
                            reason = value;
                            refresh(() {});
                          },
                        ),
                        actions: [
                          FilledButton(
                            onPressed: reason.trim().isEmpty
                                ? null
                                : () => Navigator.pop(d, reason),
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
                    if (!mounted || !c.mounted) return;
                    Navigator.pop(c);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => page = 0);
                    });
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
    final pageContext = this.context;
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
    if (!context.mounted || !pageContext.mounted) return;
    ref.invalidate(expensesProvider);
    Navigator.pop(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!pageContext.mounted) return;
      ScaffoldMessenger.of(pageContext).showSnackBar(
        const SnackBar(
          content: Text('Expense updated.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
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
            const SizedBox(height: PosStyle.roomy),
            Text('Amount', style: PosStyle.fieldLabel),
            const SizedBox(height: PosStyle.small),
            TextField(
              controller: amount,
              autofocus: true,
              inputFormatters: [PesoAmountInputFormatter()],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                prefix: Padding(
                  padding: const EdgeInsets.only(right: PosStyle.small),
                  child: Text(
                    'P',
                    style: PosStyle.grandTotal.copyWith(color: PosStyle.ink),
                  ),
                ),
              ),
              style: PosStyle.grandTotal.copyWith(color: PosStyle.ink),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: PosStyle.inset),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Category', style: PosStyle.fieldLabel),
            ),
            const SizedBox(height: PosStyle.small),
            OutlinedButton(
              onPressed: _pickCategory,
              style: OutlinedButton.styleFrom(
                foregroundColor: PosStyle.ink,
                backgroundColor: PosStyle.white,
                alignment: Alignment.centerLeft,
                minimumSize: const Size.fromHeight(PosStyle.target),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      categories
                              .where((c) => c.id == category)
                              .firstOrNull
                              ?.name ??
                          'Choose category',
                      style: PosStyle.body,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down),
                ],
              ),
            ),
            const SizedBox(height: PosStyle.inset),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Note (optional)', style: PosStyle.fieldLabel),
            ),
            const SizedBox(height: PosStyle.small),
            TextField(
              controller: note,
              maxLength: 200,
              decoration: const InputDecoration(hintText: 'Add a note'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: PosStyle.inset),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Date', style: PosStyle.fieldLabel),
            ),
            const SizedBox(height: PosStyle.small),
            OutlinedButton.icon(
              onPressed: widget.admin ? _pickDate : null,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                widget.admin
                    ? MaterialLocalizations.of(context).formatMediumDate(date)
                    : 'Today',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: PosStyle.ink,
                disabledForegroundColor: PosStyle.secondary,
                alignment: Alignment.centerLeft,
                minimumSize: const Size.fromHeight(PosStyle.target),
              ),
            ),
            const SizedBox(height: PosStyle.inset),
            const Text(
              'Inventory purchases are not expenses. Their cost is counted when sold.',
              style: PosStyle.subtitle,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: valid && !saving
                  ? () {
                      if (saving) return;
                      setState(() => saving = true);
                      FocusScope.of(context).unfocus();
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
            if (!valid)
              Padding(
                padding: const EdgeInsets.only(top: PosStyle.small),
                child: Text(
                  cents <= 0
                      ? 'Enter an amount'
                      : category == null
                      ? 'Choose a category'
                      : 'Check the note',
                  style: PosStyle.errorText,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isAfter(today) ? today : date,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  Future<void> _pickCategory() async {
    var search = '';
    final selected = await showPosSheet<int>(
      context: context,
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
                  decoration: const InputDecoration(
                    labelText: 'Search categories',
                  ),
                  onChanged: (value) => refresh(() => search = value),
                ),
              ),
              if (widget.admin)
                TextButton.icon(
                  onPressed: () async {
                    var name = '';
                    final value = await showPosDialog<String>(
                      context: sheetContext,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Add expense category'),
                        content: TextField(
                          decoration: const InputDecoration(
                            labelText: 'Category name',
                          ),
                          onChanged: (value) => name = value,
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, name),
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    );
                    if (value != null && sheetContext.mounted) {
                      await Future<void>.delayed(PosStyle.transition);
                      if (!sheetContext.mounted) return;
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
                      (c) =>
                          c.name.toLowerCase().contains(search.toLowerCase()),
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
    if (selected != null && mounted) setState(() => category = selected);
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

class PesoAmountInputFormatter extends TextInputFormatter {
  static final _valid = RegExp(r'^(?:0|[1-9][0-9]{0,8})(?:\.[0-9]{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.text.isEmpty || _valid.hasMatch(newValue.text)
      ? newValue
      : oldValue;
}
