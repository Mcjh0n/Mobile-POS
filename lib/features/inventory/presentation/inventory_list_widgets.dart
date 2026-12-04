import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';

enum InventorySort {
  name('A to Z'),
  stock('Lowest stock'),
  price('Highest price');

  const InventorySort(this.label);
  final String label;
}

List<Product> filterInventoryProducts({
  required List<Product> items,
  required String query,
  required bool admin,
  required bool lowOnly,
  required bool missingCostOnly,
  required int? categoryId,
  required InventorySort sort,
}) {
  final filtered = items
      .where(
        (item) =>
            (!lowOnly || item.isLow) &&
            (!admin ||
                !missingCostOnly ||
                (item.stock > 0 && (item.cost ?? 0) == 0)) &&
            (categoryId == null || item.categoryId == categoryId) &&
            (item.name.toLowerCase().contains(query) ||
                item.barcode.toLowerCase().contains(query)),
      )
      .toList();
  filtered.sort((a, b) {
    final order = switch (sort) {
      InventorySort.name => 0,
      InventorySort.stock => a.stock.compareTo(b.stock),
      InventorySort.price => b.price.compareTo(a.price),
    };
    return order == 0
        ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
        : order;
  });
  return filtered;
}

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
  Widget build(BuildContext context) => Column(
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
                      selectedCategory?.name ?? 'Category',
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
              tooltip: 'Clear category filter',
              onPressed: onClearCategory,
            ),
          ],
          const SizedBox(width: AppSpace.sm),
          PopupMenuButton<InventorySort>(
            tooltip: 'Sort products',
            onSelected: onSort,
            itemBuilder: (_) => [
              for (final option in InventorySort.values)
                PopupMenuItem(
                  value: option,
                  child: Row(
                    children: [
                      Expanded(child: Text(option.label)),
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
                    Text('Sort', style: AppType.chip),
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
            label: const Text('Could not load categories. Retry'),
          ),
        ),
    ],
  );
}

class InventoryNoProductsState extends StatelessWidget {
  const InventoryNoProductsState({
    super.key,
    required this.admin,
    required this.onAdd,
  });

  final bool admin;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const Icon(Icons.inventory_2_outlined, size: AppSpace.icon * 2),
        const SizedBox(height: AppSpace.md),
        Text(
          admin ? 'Add your first product to start tracking stock.' : 'There are no products to browse yet. Ask the owner to add products.',
          textAlign: TextAlign.center,
          style: AppType.body,
        ),
        if (admin) ...[
          const SizedBox(height: AppSpace.md),
          AppButton(label: 'Add product', onPressed: onAdd),
        ],
      ],
    ),
  );
}

class InventoryNoResultsState extends StatelessWidget {
  const InventoryNoResultsState({super.key, required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const Icon(Icons.search_off_outlined, size: AppSpace.icon * 2),
        const SizedBox(height: AppSpace.md),
        const Text(
          'No products match these filters.',
          textAlign: TextAlign.center,
          style: AppType.body,
        ),
        const SizedBox(height: AppSpace.md),
        AppButton(
          label: 'Clear filters',
          kind: AppButtonKind.secondary,
          onPressed: onClear,
        ),
      ],
    ),
  );
}

class InventorySearchDelegate extends SliverPersistentHeaderDelegate {
  const InventorySearchDelegate({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  double get minExtent => 112;

  @override
  double get maxExtent => 112;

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
        AppSpace.xs,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: AppSearchField(
        label: 'Search products',
        hint: 'Name or barcode',
        controller: controller,
        onChanged: onChanged,
      ),
    ),
  );

  @override
  bool shouldRebuild(covariant InventorySearchDelegate oldDelegate) =>
      controller != oldDelegate.controller ||
      onChanged != oldDelegate.onChanged;
}
