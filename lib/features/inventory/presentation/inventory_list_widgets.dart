import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/product_category.dart';
import '../domain/inventory_filter.dart';

class InventoryCategoryAndSortRow extends StatelessWidget {
  const InventoryCategoryAndSortRow({
    super.key,
    required this.selectedCategory,
    required this.categoriesState,
    required this.sort,
    required this.onCategory,
    required this.onClearCategory,
    required this.onSort,
    required this.onRetryCategories,
  });

  final ProductCategory? selectedCategory;
  final AsyncValue<List<ProductCategory>> categoriesState;
  final InventorySort sort;
  final VoidCallback onCategory;
  final VoidCallback onClearCategory;
  final ValueChanged<InventorySort> onSort;
  final VoidCallback onRetryCategories;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('inventory-category-filter'),
                onPressed: categoriesState.isLoading ? null : onCategory,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppSpace.target),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedCategory?.name ?? l10n.inventoryCategory,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_outlined),
                  ],
                ),
              ),
            ),
            if (selectedCategory != null) ...[
              const SizedBox(width: AppSpace.xs),
              AppIconButton(
                key: const ValueKey('inventory-active-category'),
                icon: Icons.close_outlined,
                tooltip: l10n.inventoryClearCategory,
                onPressed: onClearCategory,
              ),
            ],
            const SizedBox(width: AppSpace.sm),
            PopupMenuButton<InventorySort>(
              tooltip: l10n.inventorySortProducts,
              onSelected: onSort,
              itemBuilder: (_) => [
                for (final option in InventorySort.values)
                  PopupMenuItem(
                    value: option,
                    child: Row(
                      children: [
                        Expanded(child: Text(_sortLabel(l10n, option))),
                        if (option == sort)
                          const Icon(Icons.check_outlined, size: AppSpace.icon),
                      ],
                    ),
                  ),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSpace.target,
                  minHeight: AppSpace.target,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.sort_outlined),
                      const SizedBox(width: AppSpace.xs),
                      Text(l10n.inventorySort, style: AppType.chip),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (categoriesState.hasError)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onRetryCategories,
              icon: const Icon(Icons.refresh_outlined),
              label: Text(l10n.inventoryRetryCategories),
            ),
          ),
      ],
    );
  }

  String _sortLabel(AppLocalizations l10n, InventorySort sort) =>
      switch (sort) {
        InventorySort.name => l10n.inventorySortName,
        InventorySort.stock => l10n.inventorySortStock,
        InventorySort.highestStock => l10n.inventorySortHighestStock,
      };
}

class InventoryCategoryFilterButton extends StatelessWidget {
  const InventoryCategoryFilterButton({
    required this.selectedCategory,
    required this.categoriesState,
    required this.onCategory,
    required this.onClearCategory,
    required this.onRetryCategories,
    this.compact = false,
    super.key,
  });

  final ProductCategory? selectedCategory;
  final AsyncValue<List<ProductCategory>> categoriesState;
  final VoidCallback onCategory;
  final VoidCallback onClearCategory;
  final VoidCallback onRetryCategories;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          key: const ValueKey('inventory-category-filter'),
          onPressed: categoriesState.isLoading ? null : onCategory,
          icon: compact ? null : const Icon(Icons.category_outlined),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compact ? 56 : 150),
                child: Text(
                  selectedCategory?.name ?? l10n.inventoryCategory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (selectedCategory != null && compact)
                Tooltip(
                  message: l10n.inventoryClearCategory,
                  child: Semantics(
                    button: true,
                    label: l10n.inventoryClearCategory,
                    child: InkWell(
                      key: const ValueKey('inventory-active-category'),
                      onTap: onClearCategory,
                      borderRadius: AppSpace.pill,
                      child: const SizedBox.square(
                        dimension: 24,
                        child: Icon(Icons.close_outlined, size: 18),
                      ),
                    ),
                  ),
                ),
              const Icon(Icons.keyboard_arrow_down_outlined),
            ],
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AppSpace.target),
            foregroundColor: selectedCategory == null
                ? AppColors.text
                : AppColors.surface,
            backgroundColor: selectedCategory == null
                ? AppColors.surface
                : Theme.of(context).colorScheme.primary,
            side: BorderSide(
              color: selectedCategory == null
                  ? AppColors.border
                  : Theme.of(context).colorScheme.primary,
            ),
            shape: const StadiumBorder(),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpace.sm : AppSpace.md,
            ),
          ),
        ),
        if (selectedCategory != null && !compact) ...[
          const SizedBox(width: AppSpace.xs),
          AppIconButton(
            key: const ValueKey('inventory-active-category'),
            icon: Icons.close_outlined,
            tooltip: l10n.inventoryClearCategory,
            onPressed: onClearCategory,
          ),
        ],
        if (categoriesState.hasError)
          TextButton.icon(
            onPressed: onRetryCategories,
            icon: const Icon(Icons.refresh_outlined),
            label: Text(l10n.inventoryRetryCategories),
          ),
      ],
    );
  }
}

class InventorySortButton extends StatelessWidget {
  const InventorySortButton({
    required this.sort,
    required this.onSort,
    super.key,
  });

  final InventorySort sort;
  final ValueChanged<InventorySort> onSort;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return PopupMenuButton<InventorySort>(
      tooltip: l10n.inventorySortProducts,
      onSelected: onSort,
      itemBuilder: (_) => [
        for (final option in InventorySort.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                Expanded(child: Text(_sortLabel(l10n, option))),
                if (option == sort)
                  const Icon(Icons.check_outlined, size: AppSpace.icon),
              ],
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSpace.target,
          minHeight: AppSpace.target,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sort_outlined),
              const SizedBox(width: AppSpace.xs),
              Text(l10n.inventorySort, style: AppType.chip),
            ],
          ),
        ),
      ),
    );
  }
}

String _sortLabel(AppLocalizations l10n, InventorySort sort) => switch (sort) {
  InventorySort.name => l10n.inventorySortName,
  InventorySort.stock => l10n.inventorySortStock,
  InventorySort.highestStock => l10n.inventorySortHighestStock,
};

class InventoryNoProductsState extends StatelessWidget {
  const InventoryNoProductsState({
    super.key,
    required this.admin,
    required this.onAdd,
  });

  final bool admin;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return AppCard(
      child: Column(
        children: [
          const Icon(Icons.inventory_2_outlined, size: AppSpace.icon * 2),
          const SizedBox(height: AppSpace.md),
          Text(
            admin
                ? l10n.inventoryNoProductsAdmin
                : l10n.inventoryNoProductsCashier,
            textAlign: TextAlign.center,
            style: AppType.body,
          ),
          if (admin) ...[
            const SizedBox(height: AppSpace.md),
            AppButton(label: l10n.inventoryAddProduct, onPressed: onAdd),
          ],
        ],
      ),
    );
  }
}

class InventoryNoResultsState extends StatelessWidget {
  const InventoryNoResultsState({
    super.key,
    required this.onClear,
    this.message,
  });
  final VoidCallback onClear;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return AppCard(
      child: Column(
        children: [
          const Icon(Icons.search_off_outlined, size: AppSpace.icon * 2),
          const SizedBox(height: AppSpace.md),
          Text(
            message ?? l10n.inventoryNoResults,
            textAlign: TextAlign.center,
            style: AppType.body,
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: l10n.inventoryClearFilters,
            kind: AppButtonKind.secondary,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

class InventorySearchDelegate extends SliverPersistentHeaderDelegate {
  const InventorySearchDelegate({
    required this.controller,
    required this.onChanged,
    this.extent = 64,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final double extent;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: AppColors.background,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: AppSearchField(
        label: appText(context).inventorySearch,
        hint: appText(context).inventorySearchHint,
        controller: controller,
        onChanged: onChanged,
        showLabel: false,
      ),
    ),
  );

  @override
  bool shouldRebuild(covariant InventorySearchDelegate oldDelegate) =>
      controller != oldDelegate.controller ||
      onChanged != oldDelegate.onChanged ||
      extent != oldDelegate.extent;
}
