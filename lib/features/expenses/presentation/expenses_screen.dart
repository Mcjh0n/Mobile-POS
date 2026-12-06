import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/domain/product.dart';
import '../data/expense_repository.dart';
import '../domain/expense.dart';
import '../../sales/domain/sales_range.dart';
import '../../sales/presentation/sales_period_picker.dart';

part 'expense_report_actions.part.dart';
part 'expense_form.part.dart';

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
          if (admin)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('sales-period-button'),
                    onPressed: _pickRange,
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(AppSpace.largeTarget),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: Text(
                            _periodButtonLabel(context, range),
                            key: const ValueKey('sales-period-button-label'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_outlined),
                      ],
                    ),
                  ),
                ),
                if (widget.embedded) ...[
                  const SizedBox(width: AppSpace.sm),
                  AppIconButton(
                    key: const ValueKey('sales-export-button'),
                    tooltip: appText(context).expenseExport,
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
                  style: AppType.secondary.copyWith(color: AppColors.text),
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
                    data.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => Text(
                        appText(context).salesCouldNotLoadExpenses,
                        style: AppType.secondary.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                      data: (p) => FinancialMetricLine(
                        label: appText(context).expenseTotal,
                        centavos: p.total,
                        tone: FinancialTone.expenses,
                        onDark: true,
                        large: true,
                      ),
                    ),
                    data.maybeWhen(
                      data: (expenses) => Text(
                        appText(context).expenseCount(expenses.count),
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
            loading: () =>
                LoadingSkeleton(label: appText(context).expenseLoading),
            error: (_, _) => ErrorState(
              message: appText(context).salesCouldNotLoadExpenses,
              retry: () => ref.invalidate(admin ? reportProvider : ownProvider),
            ),
            data: (p) => p.entries.isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EmptyState(
                        message: admin
                            ? appText(context).expenseEmpty
                            : appText(context).expenseOwnEmpty,
                        icon: Icons.receipt_long_outlined,
                        actionLabel: appText(context).homeAddExpense,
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
                        appText(context).expenseInventoryNote,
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
                                      if (admin) ...[
                                        const Icon(
                                          Icons.trending_down_outlined,
                                          size: 18,
                                          color: AppColors.moneyExpenseLight,
                                        ),
                                        const SizedBox(width: AppSpace.xs),
                                      ],
                                      Text(
                                        pesos(e.amount),
                                        style: AppType.money.copyWith(
                                          fontSize: 18,
                                          color: admin
                                              ? AppColors.moneyExpenseLight
                                              : AppColors.text,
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
                                        StatusChip(
                                          label: appText(context).saleVoided,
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
                          child: Text(appText(context).auditLoadMore),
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
            label: Text(appText(context).homeAddExpense),
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.surface,
            shape: const StadiumBorder(),
            elevation: 0,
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
            Text(appText(context).salesExpenses),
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

  void _update(VoidCallback change) => setState(change);
}
