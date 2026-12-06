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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border, width: AppSpace.outline),
          borderRadius: AppSpace.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.segmentInset),
          child: Row(
            children: [
              for (final option in [
                (value: 0, label: l10n.salesTabReceipts),
                (value: 1, label: l10n.salesTabItems),
                (value: 2, label: l10n.salesTabExpenses),
              ])
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    selected: view == option.value,
                    label: option.value == 0
                        ? l10n.salesTransactions
                        : option.label,
                    excludeSemantics: true,
                    child: Material(
                      color: AppColors.transparent,
                      child: InkWell(
                        onTap: () => ref
                            .read(salesItemsViewProvider.notifier)
                            .selectItems(option.value),
                        borderRadius: AppSpace.pill,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: view == option.value
                                ? AppColors.brand
                                : AppColors.transparent,
                            borderRadius: AppSpace.pill,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppSpace.target,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.xs,
                              ),
                              child: Center(
                                child: Text(
                                  option.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.chip.copyWith(
                                    color: view == option.value
                                        ? AppColors.surface
                                        : AppColors.text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
