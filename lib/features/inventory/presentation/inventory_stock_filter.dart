import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/inventory_filter.dart';

class InventoryStockFilterChip extends StatelessWidget {
  const InventoryStockFilterChip({
    required this.filter,
    required this.onSelected,
    super.key,
  });

  final InventoryStockFilter filter;
  final ValueChanged<InventoryStockFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final label = switch (filter.mode) {
      InventoryStockMode.any => l10n.inventoryStockFilter,
      InventoryStockMode.low => l10n.inventoryStockLowChip,
      InventoryStockMode.exact when filter.exact == 0 =>
        l10n.inventoryStockZeroChip,
      InventoryStockMode.exact => l10n.inventoryStockLeftChip(filter.exact!),
    };
    final selected = filter.mode != InventoryStockMode.any;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpace.target),
      child: OutlinedButton.icon(
        key: const ValueKey('inventory-stock-filter'),
        onPressed: () async {
          final next = await showInventoryStockFilter(context, filter);
          if (next != null) onSelected(next);
        },
        icon: Icon(
          selected ? Icons.check_outlined : Icons.inventory_2_outlined,
        ),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            const Icon(Icons.arrow_drop_down_outlined),
          ],
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: selected ? AppColors.surface : AppColors.text,
          backgroundColor: selected
              ? Theme.of(context).colorScheme.primary
              : AppColors.surface,
          side: BorderSide(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : AppColors.border,
          ),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        ),
      ),
    );
  }
}

Future<InventoryStockFilter?> showInventoryStockFilter(
  BuildContext context,
  InventoryStockFilter selected,
) {
  final l10n = appText(context);
  return showModalBottomSheet<InventoryStockFilter>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      var choice = selected;
      final count = TextEditingController(
        text: selected.mode == InventoryStockMode.exact
            ? '${selected.exact}'
            : '',
      );
      var customSelected =
          selected.mode == InventoryStockMode.exact && selected.exact! > 3;
      int? customValue = customSelected ? selected.exact : null;
      return StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .85,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
                MediaQuery.viewInsetsOf(context).bottom + AppSpace.lg,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: AppSpace.pill,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(l10n.inventoryStockSheetTitle, style: AppType.section),
                  for (final filter in [
                    const InventoryStockFilter.any(),
                    const InventoryStockFilter.low(),
                    const InventoryStockFilter.exact(0),
                    const InventoryStockFilter.exact(1),
                    const InventoryStockFilter.exact(2),
                    const InventoryStockFilter.exact(3),
                  ])
                    _StockChoiceRow(
                      label: _stockOptionLabel(l10n, filter),
                      selected: choice == filter,
                      onPressed: () => Navigator.pop(sheetContext, filter),
                    ),
                  _StockChoiceRow(
                    label: l10n.inventoryStockExactNumber,
                    selected: customSelected,
                    onPressed: () => setSheetState(() {
                      customSelected = true;
                      customValue ??= 4;
                      choice = InventoryStockFilter.exact(customValue!);
                      count.text = '$customValue';
                    }),
                  ),
                  if (customSelected) ...[
                    TextField(
                      controller: count,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: InputDecoration(
                        labelText: l10n.inventoryStockExactNumber,
                        counterText: '',
                      ),
                      onChanged: (value) {
                        final parsed = int.tryParse(value);
                        setSheetState(() {
                          customValue = parsed != null && parsed >= 0
                              ? parsed
                              : null;
                          if (customValue != null) {
                            choice = InventoryStockFilter.exact(customValue!);
                          }
                        });
                      },
                    ),
                    AppButton(
                      label: l10n.inventoryStockApplyFilter,
                      onPressed: customValue != null
                          ? () => Navigator.pop(sheetContext, choice)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

String _stockOptionLabel(AppLocalizations l10n, InventoryStockFilter filter) =>
    switch (filter.mode) {
      InventoryStockMode.any => l10n.inventoryStockAny,
      InventoryStockMode.low => l10n.inventoryLowStock,
      InventoryStockMode.exact when filter.exact == 0 =>
        l10n.inventoryStockZeroOption,
      InventoryStockMode.exact => l10n.inventoryStockExactLabel(filter.exact!),
    };

class _StockChoiceRow extends StatelessWidget {
  const _StockChoiceRow({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: SizedBox(
      height: 56,
      child: InkWell(
        onTap: onPressed,
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : AppColors.text,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(child: Text(label, style: AppType.body)),
          ],
        ),
      ),
    ),
  );
}
