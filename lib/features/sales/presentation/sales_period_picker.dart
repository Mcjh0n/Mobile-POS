import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/sales_range.dart';

typedef SalesPeriodSelection = ({String label, SalesRange range});

Future<SalesPeriodSelection?> showSalesPeriodPicker({
  required BuildContext context,
  required SalesRange current,
  bool cashier = false,
}) async {
  final today = DateUtils.dateOnly(DateTime.now());
  const labels = <String, String>{
    'Today': 'today',
    'Yesterday': 'yesterday',
    'Last 7 days': 'week',
    'This month': 'month',
  };
  final options = [
    for (final label in labels.keys)
      if (!cashier || label != 'This month') label,
    if (!cashier) ...['All time', 'Pick date'],
  ];
  final label = await showPosSheet<String>(
    context: context,
    builder: (sheetContext) => ListView(
      shrinkWrap: true,
      padding: PosStyle.page,
      children: [
        const Text('Select period', style: PosStyle.section),
        const SizedBox(height: PosStyle.gap),
        for (final option in options)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: ListTile(
              key: ValueKey(
                'sales-period-option-${switch (option) {
                  'Today' => 'today',
                  'Yesterday' => 'yesterday',
                  'Last 7 days' => 'week',
                  'This month' => 'month',
                  'All time' => 'all',
                  _ => 'custom',
                }}',
              ),
              title: Text(option, style: PosStyle.body),
              trailing: _isSelected(option, current, today)
                  ? const Icon(Icons.check, color: PosStyle.blue)
                  : null,
              onTap: () => Navigator.pop(sheetContext, option),
            ),
          ),
      ],
    ),
  );
  if (label == null || !context.mounted) return null;

  if (label == 'Pick date') {
    await Future<void>.delayed(PosStyle.transition);
    if (!context.mounted) return null;
    final mode = await showPosSheet<bool>(
      context: context,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: PosStyle.page,
        children: [
          const Text('Pick date', style: PosStyle.section),
          const SizedBox(height: PosStyle.gap),
          ListTile(
            minTileHeight: 56,
            leading: const Icon(Icons.event_outlined),
            title: const Text('One date', style: PosStyle.body),
            onTap: () => Navigator.pop(sheetContext, false),
          ),
          ListTile(
            minTileHeight: 56,
            leading: const Icon(Icons.date_range_outlined),
            title: const Text('Date range', style: PosStyle.body),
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
      return (label: label, range: SalesRange(picked.start, picked.end));
    }
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1970),
      lastDate: today,
      initialDate: current.end.isAfter(today) ? today : current.end,
    );
    if (picked == null || !context.mounted) return null;
    return (label: label, range: SalesRange(picked, picked));
  }

  if (label == 'All time') {
    return (label: label, range: SalesRange(null, today));
  }
  final start = switch (label) {
    'Yesterday' => nextDay(today, -1),
    'Last 7 days' => nextDay(today, -6),
    'This month' => DateTime(today.year, today.month),
    _ => today,
  };
  return (
    label: label,
    range: SalesRange(start, label == 'Yesterday' ? start : today),
  );
}

bool _isSelected(String label, SalesRange range, DateTime today) {
  final start = range.start;
  return switch (label) {
    'Today' => start == today && range.end == today,
    'Yesterday' => start == nextDay(today, -1) && range.end == start,
    'Last 7 days' => start == nextDay(today, -6) && range.end == today,
    'This month' => start == DateTime(today.year, today.month),
    'All time' => start == null,
    _ => false,
  };
}
