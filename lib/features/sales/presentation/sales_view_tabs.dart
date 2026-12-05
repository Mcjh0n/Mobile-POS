import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../auth/data/authentication.dart';

final salesItemsViewProvider = NotifierProvider<SalesItemsViewController, int>(
  SalesItemsViewController.new,
);

class SalesItemsViewController extends Notifier<int> {
  @override
  int build() => 0;

  void selectItems(int view) => state = view;
}

class SalesViewSegmentedControl extends ConsumerWidget {
  const SalesViewSegmentedControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(sessionProvider)?.isAdmin != true) {
      return const SizedBox.shrink();
    }
    final view = ref.watch(salesItemsViewProvider);
    final l10n = appText(context);
    return Padding(
      key: const ValueKey('sales-view-segmented-control'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      child: SegmentedButton<int>(
        segments: [
          ButtonSegment(
            value: 0,
            label: Text(
              l10n.salesTabReceipts,
              semanticsLabel: l10n.salesTransactions,
              textAlign: TextAlign.center,
            ),
          ),
          ButtonSegment(
            value: 1,
            label: Text(l10n.salesTabItems, textAlign: TextAlign.center),
          ),
          ButtonSegment(
            value: 2,
            label: Text(l10n.salesTabExpenses, textAlign: TextAlign.center),
          ),
        ],
        selected: {view},
        showSelectedIcon: false,
        style: ButtonStyle(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: AppSpace.xs,
              vertical: AppSpace.md,
            ),
          ),
          textStyle: WidgetStatePropertyAll(AppType.chip),
          minimumSize: const WidgetStatePropertyAll(
            Size.fromHeight(AppSpace.target),
          ),
        ),
        onSelectionChanged: (selection) => ref
            .read(salesItemsViewProvider.notifier)
            .selectItems(selection.single),
      ),
    );
  }
}
