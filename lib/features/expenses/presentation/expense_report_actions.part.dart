part of 'expenses_screen.dart';

extension _ExpenseReportActions on _ExpensesScreenState {
  Widget _categoryBars(ExpensePage page) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: appText(context).expenseByCategory),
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
            semanticsLabel: appText(context).expenseChartPercent(
              category.category,
              page.total == 0
                  ? 0
                  : (category.amount * 100 / page.total).round(),
            ),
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
    if (start == null) return appText(context).salesAllTimeLabel;
    if (start == today && range.end == today) {
      return appText(context).salesToday;
    }
    final yesterday = DateUtils.addDaysToDate(today, -1);
    if (start == yesterday && range.end == yesterday) {
      return appText(context).salesYesterday;
    }
    if (start == DateUtils.addDaysToDate(today, -6) && range.end == today) {
      return appText(context).salesLast7Days;
    }
    if (start == DateTime(today.year, today.month) && range.end == today) {
      return appText(context).salesThisMonth;
    }
    final format = MaterialLocalizations.of(context).formatMediumDate;
    return start == range.end
        ? format(range.end)
        : '${format(start)} – ${format(range.end)}';
  }

  String _periodDescription(BuildContext context, SalesRange range) {
    final end = MaterialLocalizations.of(context).formatMediumDate(range.end);
    if (range.start == null) return appText(context).salesAllTimeThrough(end);
    final start = MaterialLocalizations.of(context)
        .formatMediumDate(range.start!);
    return range.start == range.end ? end : '$start – $end';
  }

  Future<void> _export(ExpensePage page, SalesRange range) async {
    if (exporting) return;
    _update(() => exporting = true);
    try {
      final bytes = await ref
          .read(expenseRepositoryProvider)
          .export(range, languageCode: appText(context).localeName);
      if (!mounted) return;
      final firstDate =
          range.start ?? page.entries.lastOrNull?.date ?? range.end;
      final path = await FilePicker.saveFile(
        fileName: 'expenses_${isoDay(firstDate)}_to_${isoDay(range.end)}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: appText(context).expenseSaveReport,
      );
      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appText(context).expenseReportSaved),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ExpenseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appText(context).expenseExportFailed)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appText(context).expenseExportFailed)),
        );
      }
    } finally {
      if (mounted) _update(() => exporting = false);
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
      _update(() {
        selectedRange = selection.range;
        page = 0;
      });
    }
  }

  Future<void> _add(BuildContext context) async {
    if (adding) return;
    final pageContext = this.context;
    _update(() => adding = true);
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
            title: Text(appText(context).expenseConfirm),
            content: Text(appText(c).expenseAmountCheck(pesos(result.amount))),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(appText(context).cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(appText(context).commonConfirm),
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
        appText(context)
            .expenseSaved(pesos(result.amount), result.categoryName),
      );
    } on ExpenseException {
      if (pageContext.mounted) {
        _postMessage(pageContext, appText(pageContext).expenseSaveFailed);
      }
    } finally {
      if (mounted) _update(() => adding = false);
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
        padding: PosStyle.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(expense.category, style: PosStyle.section),
            Text(expense.note),
            Text(pesos(expense.amount)),
            Text(
              expense.voided
                  ? appText(context).saleVoided
                  : appText(c).expenseEnteredBy(expense.enteredBy),
            ),
            if (expense.voidReason case final reason?)
              Text(appText(c).expenseReason(reason)),
            if (!expense.voided)
              TextButton(
                onPressed: () => _editExpense(c, expense),
                child: Text(appText(context).commonEdit),
              ),
            if (!expense.voided)
              TextButton(
                onPressed: () async {
                  var reason = '';
                  final value = await showPosDialog<String>(
                    context: c,
                    builder: (d) => StatefulBuilder(
                      builder: (d, refresh) => AlertDialog(
                        title: Text(appText(context).expenseVoid),
                        content: TextField(
                          maxLength: 200,
                          decoration: InputDecoration(
                            labelText: appText(context).reason,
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
                            child: Text(appText(context).saleVoidAction),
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
                      if (mounted) _update(() => page = 0);
                    });
                  }
                },
                child: Text(appText(context).saleVoidAction),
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
        SnackBar(
          content: Text(appText(context).expenseUpdated),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }
}
