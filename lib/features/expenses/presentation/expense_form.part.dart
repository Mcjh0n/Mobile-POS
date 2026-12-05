part of 'expenses_screen.dart';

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
        padding: PosStyle.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existing == null
                  ? appText(context).homeAddExpense
                  : appText(context).expenseEdit,
              style: PosStyle.section,
            ),
            const SizedBox(height: PosStyle.roomy),
            Text(appText(context).expenseAmount, style: PosStyle.fieldLabel),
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
              child: Text(
                appText(context).commonCategory,
                style: PosStyle.fieldLabel,
              ),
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
                          appText(context).expenseChooseCategory,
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
              child: Text(
                appText(context).expenseNoteOptional,
                style: PosStyle.fieldLabel,
              ),
            ),
            const SizedBox(height: PosStyle.small),
            TextField(
              controller: note,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: appText(context).expenseAddNote,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: PosStyle.inset),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                appText(context).expenseDate,
                style: PosStyle.fieldLabel,
              ),
            ),
            const SizedBox(height: PosStyle.small),
            OutlinedButton.icon(
              onPressed: widget.admin ? _pickDate : null,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                widget.admin
                    ? MaterialLocalizations.of(context).formatMediumDate(date)
                    : appText(context).salesToday,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: PosStyle.ink,
                disabledForegroundColor: PosStyle.secondary,
                alignment: Alignment.centerLeft,
                minimumSize: const Size.fromHeight(PosStyle.target),
              ),
            ),
            const SizedBox(height: PosStyle.inset),
            Text(
              appText(context).expenseInventoryFormNote,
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
              child: Text(
                widget.existing == null
                    ? appText(context).save
                    : appText(context).inventoryImportUpdate,
              ),
            ),
            if (!valid)
              Padding(
                padding: const EdgeInsets.only(top: PosStyle.small),
                child: Text(
                  cents <= 0
                      ? appText(context).expenseEnterAmount
                      : category == null
                      ? appText(context).inventorySelectCategoryPrompt
                      : appText(context).expenseCheckNote,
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
                padding: PosStyle.page,
                child: TextField(
                  decoration: InputDecoration(
                    labelText: appText(context).inventorySearchCategories,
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
                        title: Text(appText(context).expenseAddCategory),
                        content: TextField(
                          decoration: InputDecoration(
                            labelText: appText(context).inventoryCategoryName,
                          ),
                          onChanged: (value) => name = value,
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, name),
                            child: Text(appText(context).inventoryAdd),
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
                  label: Text(appText(context).inventoryAddCategory),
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
