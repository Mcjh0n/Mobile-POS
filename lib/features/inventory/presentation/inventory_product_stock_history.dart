import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/stock_repository.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/inventory_repository.dart';

class ProductStockHistory extends ConsumerStatefulWidget {
  const ProductStockHistory({super.key, required this.productId});
  final int productId;

  @override
  ConsumerState<ProductStockHistory> createState() =>
      _ProductStockHistoryState();
}

class _ProductStockHistoryState extends ConsumerState<ProductStockHistory> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _StockHistoryTitle(),
      const SizedBox(height: AppSpace.sm),
      ref
          .watch(stockHistoryProvider(widget.productId))
          .when(
            loading: () =>
                const LoadingSkeleton(label: 'Loading stock history'),
            error: (_, _) => ErrorState(
              message: 'Could not load stock history.',
              retry: () =>
                  ref.invalidate(stockHistoryProvider(widget.productId)),
            ),
            data: (entries) {
              if (entries.isEmpty) {
                return const AppCard(child: _StockHistoryEmpty());
              }
              final visible = _showAll ? entries : entries.take(3).toList();
              final days = <DateTime, List<StockHistoryEntry>>{};
              for (final entry in visible) {
                final day = DateUtils.dateOnly(entry.date);
                days.putIfAbsent(day, () => []).add(entry);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in days.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpace.xs,
                        top: AppSpace.sm,
                        bottom: AppSpace.sm,
                      ),
                      child: Text(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(group.key),
                        style: AppType.row,
                      ),
                    ),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (index, entry) in group.value.indexed) ...[
                            _StockHistoryRow(entry: entry),
                            if (index < group.value.length - 1)
                              const Divider(height: 1, indent: AppSpace.lg),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                  ],
                  if (entries.length > 3)
                    TextButton(
                      onPressed: () => setState(() => _showAll = !_showAll),
                      child: Text(
                        _showAll
                            ? 'Show recent changes'
                            : 'View all ${entries.length} changes',
                      ),
                    ),
                ],
              );
            },
          ),
    ],
  );
}

class _StockHistoryRow extends StatelessWidget {
  const _StockHistoryRow({required this.entry});
  final StockHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final positive = entry.quantity > 0;
    final quantity = '${positive ? '+' : ''}${entry.quantity}';
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(entry.date));
    return Padding(
      padding: AppSpace.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppBadge(
                label:
                    '$quantity ${entry.quantity.abs() == 1 ? 'unit' : 'units'}',
                icon: positive
                    ? Icons.arrow_upward_outlined
                    : Icons.arrow_downward_outlined,
                foreground: positive ? AppColors.success : AppColors.danger,
                background: positive
                    ? AppColors.successSurface
                    : AppColors.dangerSurface,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(child: Text(entry.reason, style: AppType.row)),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text('$time · ${entry.user}', style: AppType.secondary),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Before ${entry.previousStock} · After ${entry.stock}',
            style: AppType.secondary,
          ),
          if (entry.note.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs),
            Text(entry.note, style: AppType.secondary),
          ],
        ],
      ),
    );
  }
}

class _StockHistoryTitle extends StatelessWidget {
  const _StockHistoryTitle();

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text('Stock history', style: AppType.section),
  );
}

class _StockHistoryEmpty extends StatelessWidget {
  const _StockHistoryEmpty();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Column(
      children: [
        Icon(
          Icons.history_outlined,
          size: AppSpace.icon * 2,
          color: AppColors.secondary,
        ),
        SizedBox(height: AppSpace.md),
        Text(
          'No stock changes yet.',
          textAlign: TextAlign.center,
          style: AppType.body,
        ),
      ],
    ),
  );
}
