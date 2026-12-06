import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory_filter.dart';
import '../domain/product_category.dart';
import 'inventory_list_widgets.dart';
import 'inventory_product_card.dart';
import 'quick_add_stock_sheet.dart';

class InventoryProductResults extends ConsumerWidget {
  const InventoryProductResults({
    required this.query,
    required this.page,
    required this.categoryId,
    required this.stockFilter,
    required this.sort,
    required this.missingCostOnly,
    required this.selectedCategory,
    required this.categoriesState,
    required this.admin,
    required this.onCategory,
    required this.onClearCategory,
    required this.onRetryCategories,
    required this.onSort,
    required this.onLoadMore,
    required this.onClearFilters,
    required this.onAddProduct,
    super.key,
  });

  final String query;
  final int page;
  final int? categoryId;
  final InventoryStockFilter stockFilter;
  final InventorySort sort;
  final bool missingCostOnly;
  final ProductCategory? selectedCategory;
  final AsyncValue<List<ProductCategory>> categoriesState;
  final bool admin;
  final VoidCallback onCategory;
  final VoidCallback onClearCategory;
  final VoidCallback onRetryCategories;
  final ValueChanged<InventorySort> onSort;
  final VoidCallback onLoadMore;
  final VoidCallback onClearFilters;
  final VoidCallback onAddProduct;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
    final pageStates = [
      for (var pageIndex = 0; pageIndex <= page; pageIndex++)
        ref.watch(
          inventoryPageProvider(
            InventoryQuery(
              search: query,
              categoryId: categoryId,
              stock: stockFilter,
              sort: sort,
              missingCostOnly: missingCostOnly,
              page: pageIndex,
            ),
          ),
        ),
    ];
    if (pageStates.any((state) => state.hasError)) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: AppSpace.page,
          child: ErrorState(
            message: l10n.inventoryCouldNotLoad,
            retry: () => ref.invalidate(inventoryPageProvider),
          ),
        ),
      );
    }
    if (pageStates.any((state) => state.isLoading || !state.hasValue)) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: AppSpace.page,
          child: LoadingSkeleton(label: l10n.inventoryLoading),
        ),
      );
    }
    final loadedPages = pageStates
        .map((state) => state.requireValue)
        .toList(growable: false);
    final products = loadedPages
        .expand((page) => page.products)
        .toList(growable: false);
    final total = loadedPages.first.total;
    return SliverList.builder(
      itemCount: products.isEmpty
          ? 2
          : products.length + (products.length < total ? 2 : 1),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.md,
              AppSpace.lg,
              AppSpace.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.inventoryProductCount(total),
                      style: AppType.row,
                    ),
                  ),
                ),
                InventoryCategoryFilterButton(
                  selectedCategory: selectedCategory,
                  categoriesState: categoriesState,
                  onCategory: onCategory,
                  onClearCategory: onClearCategory,
                  onRetryCategories: onRetryCategories,
                  compact: true,
                ),
                const SizedBox(width: AppSpace.xs),
                InventorySortButton(sort: sort, onSort: onSort),
              ],
            ),
          );
        }
        if (products.isEmpty) {
          if (total == 0 &&
              query.isEmpty &&
              categoryId == null &&
              stockFilter.mode == InventoryStockMode.any &&
              !missingCostOnly) {
            return Padding(
              padding: AppSpace.page,
              child: InventoryNoProductsState(
                admin: admin,
                onAdd: onAddProduct,
              ),
            );
          }
          final message = stockFilter.mode == InventoryStockMode.exact
              ? l10n.inventoryStockNoResults(stockFilter.exact!)
              : l10n.inventoryNoResults;
          return Padding(
            padding: AppSpace.page,
            child: InventoryNoResultsState(
              message: message,
              onClear: onClearFilters,
            ),
          );
        }
        if (index == products.length + 1) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              0,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: OutlinedButton(
              onPressed: onLoadMore,
              child: Text(l10n.inventoryLoadMore),
            ),
          );
        }
        final product = products[index - 1];
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            0,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: ProductSummary(
            product: product,
            admin: admin,
            onOpen: () => context.push('/inventory/product/${product.id}'),
            onAddStock: admin
                ? () => openQuickAddStock(context, ref, product)
                : null,
          ),
        );
      },
    );
  }
}
