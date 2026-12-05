import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_text.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/sales_range.dart';

final salesCalendarClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

typedef SalesPeriodSelection = ({String label, SalesRange range});

Future<SalesPeriodSelection?> showSalesPeriodPicker({
  required BuildContext context,
  required SalesRange current,
  bool cashier = false,
}) async {
  final today = DateUtils.dateOnly(DateTime.now());
  final l10n = appText(context);
  final presets = <({String id, String label})>[
    (id: 'today', label: l10n.salesToday),
    (id: 'yesterday', label: l10n.salesYesterday),
    (id: 'week', label: l10n.salesLast7Days),
    if (!cashier) (id: 'month', label: l10n.salesThisMonth),
    if (!cashier) (id: 'all', label: l10n.salesAllTimeLabel),
    if (!cashier) (id: 'custom', label: l10n.salesPickDate),
  ];
  final selectedId = await showPosSheet<String>(
    context: context,
    builder: (sheetContext) => ListView(
      shrinkWrap: true,
      padding: PosStyle.page,
      children: [
        Text(l10n.salesSelectPeriod, style: PosStyle.section),
        const SizedBox(height: PosStyle.gap),
        for (final option in presets)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: ListTile(
              key: ValueKey('sales-period-option-${option.id}'),
              title: Text(option.label, style: PosStyle.body),
              trailing: _isSelected(option.id, current, today)
                  ? const Icon(Icons.check, color: PosStyle.blue)
                  : null,
              onTap: () => Navigator.pop(sheetContext, option.id),
            ),
          ),
      ],
    ),
  );
  if (selectedId == null || !context.mounted) return null;

  if (selectedId == 'custom') {
    await Future<void>.delayed(PosStyle.transition);
    if (!context.mounted) return null;
    final mode = await showPosSheet<bool>(
      context: context,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: PosStyle.page,
        children: [
          Text(l10n.salesPickDate, style: PosStyle.section),
          const SizedBox(height: PosStyle.gap),
          ListTile(
            minTileHeight: 56,
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.salesOneDate, style: PosStyle.body),
            onTap: () => Navigator.pop(sheetContext, false),
          ),
          ListTile(
            minTileHeight: 56,
            leading: const Icon(Icons.date_range_outlined),
            title: Text(l10n.salesDateRange, style: PosStyle.body),
            onTap: () => Navigator.pop(sheetContext, true),
          ),
        ],
      ),
    );
    if (mode == null || !context.mounted) return null;
    await Future<void>.delayed(PosStyle.transition);
    if (!context.mounted) return null;
    if (mode) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1970),
        lastDate: today,
        initialDateRange: DateTimeRange(
          start: current.start ?? current.end,
          end: current.end,
        ),
      );
      if (picked == null || !context.mounted) return null;
      return (
        label: l10n.salesCustomRange,
        range: SalesRange(picked.start, picked.end),
      );
    }
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1970),
      lastDate: today,
      initialDate: current.end.isAfter(today) ? today : current.end,
    );
    if (picked == null || !context.mounted) return null;
    return (label: l10n.salesCustomRange, range: SalesRange(picked, picked));
  }

  if (selectedId == 'all') {
    return (label: l10n.salesAllTimeLabel, range: SalesRange(null, today));
  }
  final start = switch (selectedId) {
    'yesterday' => nextDay(today, -1),
    'week' => nextDay(today, -6),
    'month' => DateTime(today.year, today.month),
    _ => today,
  };
  final label = switch (selectedId) {
    'yesterday' => l10n.salesYesterday,
    'week' => l10n.salesLast7Days,
    'month' => l10n.salesThisMonth,
    _ => l10n.salesToday,
  };
  return (
    label: label,
    range: SalesRange(start, selectedId == 'yesterday' ? start : today),
  );
}

bool _isSelected(String id, SalesRange range, DateTime today) {
  final start = range.start;
  return switch (id) {
    'today' => start == today && range.end == today,
    'yesterday' => start == nextDay(today, -1) && range.end == start,
    'week' => start == nextDay(today, -6) && range.end == today,
    'month' => start == DateTime(today.year, today.month),
    'all' => start == null,
    _ => false,
  };
}
