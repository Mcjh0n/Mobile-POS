import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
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
  bool exporting = false;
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
    final body = RefreshIndicator(
      onRefresh: () =>
          ref.refresh(admin ? reportProvider.future : ownProvider.future),
      child: ListView(
        padding: posPagePadding(context),
        children: [
          if (widget.embedded)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: Semantics(
                header: true,
                child: Text('Expenses', style: AppType.title),
              ),
            ),
          if (admin)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('sales-period-button'),
                    onPressed: _pickRange,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _periodButtonLabel(context, range),
                      key: const ValueKey('sales-period-button-label'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(AppSpace.largeTarget),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                if (widget.embedded) ...[
                  const SizedBox(width: AppSpace.sm),
                  AppIconButton(
                    key: const ValueKey('sales-export-button'),
                    tooltip: 'Export expenses to Excel',
                    icon: Icons.file_download_outlined,
                    onPressed: exporting || !data.hasValue
                        ? null
                        : () => _export(data.requireValue, range),
                  ),
                ],
              ],
            ),
          if (admin)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpace.xs,
                bottom: AppSpace.md,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  _periodDescription(context, range),
                  key: const ValueKey('sales-selected-period'),
                  style: AppType.secondary.copyWith(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (admin) const SizedBox(height: AppSpace.md),
          if (admin)
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: AppColors.hero,
                borderRadius: AppSpace.card,
                boxShadow: AppColors.heroShadow,
              ),
              child: Padding(
                padding: AppSpace.page,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total expenses',
                      style: AppType.body.copyWith(color: AppColors.surface),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    data.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => Text(
                        'Could not load expenses.',
                        style: AppType.secondary.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                      data: (p) => MoneyText(p.total, color: AppColors.surface),
                    ),
                    data.maybeWhen(
                      data: (expenses) => Text(
                        posCount(expenses.count, 'expense'),
                        style: AppType.secondary.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpace.md),
          data.when(
            loading: () => const LoadingSkeleton(label: 'Loading expenses'),
            error: (_, _) => ErrorState(
              message: 'Could not load expenses.',
              retry: () => ref.invalidate(admin ? reportProvider : ownProvider),
            ),
            data: (p) => p.entries.isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EmptyState(
                        message: admin
                            ? 'No expenses in this period.'
                            : 'You have not added an expense today.',
                        icon: Icons.receipt_long_outlined,
                        actionLabel: 'Add expense',
                        onAction: () {
                          if (!adding) _add(context);
                        },
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (admin && p.byCategory.isNotEmpty) ...[
                        _categoryBars(p),
                        const SizedBox(height: AppSpace.md),
                      ],
                      Text(
                        'Inventory purchases are not expenses. Their cost is counted when the items are sold.',
                        style: AppType.secondary,
                      ),
                      const SizedBox(height: AppSpace.md),
                      for (final (index, e) in p.entries.indexed) ...[
                        if (index == 0 ||
                            !DateUtils.isSameDay(
                              e.date,
                              p.entries[index - 1].date,
                            ))
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpace.sm,
                              bottom: AppSpace.xs,
                            ),
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(e.date),
                              style: AppType.section,
                            ),
                          ),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: InkWell(
                            borderRadius: AppSpace.card,
                            onTap: admin ? () => _details(context, e) : null,
                            child: Padding(
                              padding: AppSpace.page,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _categoryIcon(e.category),
                                        color: AppColors.info,
                                      ),
                                      const SizedBox(width: AppSpace.sm),
                                      Expanded(
                                        child: Text(
                                          e.category,
                                          style: AppType.row,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpace.sm),
                                      Text(
                                        pesos(e.amount),
                                        style: AppType.money.copyWith(
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (e.note.isNotEmpty) ...[
                                    const SizedBox(height: AppSpace.xs),
                                    Text(e.note, style: AppType.body),
                                  ],
                                  const SizedBox(height: AppSpace.xs),
                                  Wrap(
                                    spacing: AppSpace.sm,
                                    runSpacing: AppSpace.xs,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '${e.enteredBy} · ${TimeOfDay.fromDateTime(e.date).format(context)}',
                                        style: AppType.secondary,
                                      ),
                                      if (e.voided)
                                        const StatusChip(
                                          label: 'Voided',
                                          tone: StatusTone.danger,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (p.entries.length >= 30)
                        TextButton(
                          onPressed: () => setState(() => page++),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(AppSpace.target),
                          ),
                          child: const Text('Load more'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
    final addAction = knownEmpty || !data.hasValue
        ? null
        : FloatingActionButton.extended(
            onPressed: adding ? null : () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text('Add expense'),
          );
    if (widget.embedded) {
      return Stack(
        fit: StackFit.expand,
        children: [
          body,
          if (addAction != null)
            Positioned(
              right: AppSpace.lg,
              bottom: AppSpace.lg,
              child: addAction,
            ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Expenses'),
            Text(
              shop,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.secondary.copyWith(
                fontSize: 14,
                color: AppColors.surface,
              ),
            ),
          ],
        ),
      ),
      body: body,
      floatingActionButton: addAction,
    );
  }

  Widget _categoryBars(ExpensePage page) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader(title: 'Spending by category'),
        const SizedBox(height: AppSpace.md),
        for (final (index, category) in page.byCategory.indexed) ...[
          Row(
            children: [
              Expanded(child: Text(category.category, style: AppType.row)),
              Text(pesos(category.amount), style: AppType.money),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          LinearProgressIndicator(
            value: page.total == 0 ? 0 : category.amount / page.total,
            minHeight: AppSpace.sm,
            borderRadius: AppSpace.pill,
            semanticsLabel:
                '${category.category}: ${page.total == 0 ? 0 : (category.amount * 100 / page.total).round()} percent of expenses',
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            page.total == 0
                ? '0% of expenses'
                : '${(category.amount * 100 / page.total).toStringAsFixed(1)}% of expenses',
            style: AppType.secondary,
          ),
          if (index < page.byCategory.length - 1)
            const SizedBox(height: AppSpace.md),
        ],
      ],
    ),
  );

  String _periodButtonLabel(BuildContext context, SalesRange range) {
    final today = DateUtils.dateOnly(DateTime.now());
    final start = range.start;
    if (start == null) return 'All time';
    if (start == today && range.end == today) return 'Today';
    final yesterday = DateUtils.addDaysToDate(today, -1);
    if (start == yesterday && range.end == yesterday) return 'Yesterday';
    if (start == DateUtils.addDaysToDate(today, -6) && range.end == today) {
      return 'Last 7 days';
    }
    if (start == DateTime(today.year, today.month) && range.end == today) {
      return 'This month';
    }
    final format = MaterialLocalizations.of(context).formatMediumDate;
    return start == range.end
        ? format(range.end)
        : '${format(start)} – ${format(range.end)}';
  }

  String _periodDescription(BuildContext context, SalesRange range) {
    final end = MaterialLocalizations.of(context).formatMediumDate(range.end);
    if (range.start == null) return 'All time through $end';
    final start = MaterialLocalizations.of(context)
        .formatMediumDate(range.start!);
    return range.start == range.end ? end : '$start – $end';
  }

  Future<void> _export(ExpensePage page, SalesRange range) async {
    if (exporting) return;
    setState(() => exporting = true);
    try {
      final bytes = await ref.read(expenseRepositoryProvider).export(range);
      if (!mounted) return;
      final firstDate =
          range.start ?? page.entries.lastOrNull?.date ?? range.end;
      final path = await FilePicker.saveFile(
        fileName: 'expenses_${isoDay(firstDate)}_to_${isoDay(range.end)}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Save expenses report',
      );
      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Expenses report saved.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ExpenseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export expenses.')),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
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
