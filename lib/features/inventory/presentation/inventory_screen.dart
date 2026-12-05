import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../../settings/data/settings_repository.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product_category.dart';
import 'category_picker_sheet.dart';
import 'inventory_actions_sheet.dart';
import 'inventory_error.dart';
import 'inventory_list_widgets.dart';
import 'inventory_product_card.dart';
import 'inventory_value_card.dart';
import 'quick_add_stock_sheet.dart';

export 'inventory_product_card.dart' show ProductSummary;
export 'inventory_product_details.dart' show ProductDetails;

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchController = TextEditingController();
  final _search = ValueNotifier<String>('');
  int? _categoryFilterId;
  bool _lowOnly = false;
  bool _missingCostOnly = false;
  bool _savingValueDisplay = false;
  bool _exporting = false;
  InventorySort _sort = InventorySort.name;

  @override
  void dispose() {
    _searchController.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _chooseCategory(
    List<ProductCategory> categories, {
    required bool admin,
  }) async {
    final selected = await showProductCategoryPicker(
      context: context,
      categories: categories,
      selectedId: _categoryFilterId,
      onCreate: admin
          ? (name) => ref.read(categoryRepositoryProvider).create(name)
          : null,
    );
    if (mounted && selected != null) {
      setState(() => _categoryFilterId = selected.id);
    }
  }

  Future<void> _openActions() async {
    final action = await showInventoryActions(context);
    if (!mounted || action == null) return;
    switch (action) {
      case InventoryAction.receive:
        context.push('/inventory/receive');
        return;
      case InventoryAction.importExcel:
        context.push('/inventory/import');
        return;
      case InventoryAction.exportExcel:
        _export();
        return;
    }
  }

  Future<void> _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final l10n = appText(context);
      final bytes = await ref
          .read(inventoryRepositoryProvider)
          .exportExcel(languageCode: l10n.localeName);
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        fileName: 'inventory.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: l10n.inventoryExportExcel,
      );
      if (mounted && path != null) {
        AppSnackbar.show(context, l10n.inventorySaved);
      }
    } on InventoryException catch (error) {
      if (mounted) showInventoryError(context, error);
    } catch (_) {
      if (mounted) {
        showInventoryError(context, appText(context).inventoryExportFailed);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _setValueExpanded(bool expanded) async {
    setState(() => _savingValueDisplay = true);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setInventoryDisplay(expanded: expanded);
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _savingValueDisplay = false);
    }
  }

  void _clearFilters() {
    setState(() {
      _categoryFilterId = null;
      _lowOnly = false;
      _missingCostOnly = false;
      _sort = InventorySort.name;
    });
    _searchController.clear();
    _search.value = '';
  }

  void _clearCategoryFilter() => setState(() => _categoryFilterId = null);

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final products = ref.watch(inventoryProductsProvider);
    final categoriesState = ref.watch(allProductCategoriesProvider);
    final categories =
        categoriesState.asData?.value ?? const <ProductCategory>[];
    final selectedCategory = categories
        .where((category) => category.id == _categoryFilterId)
        .firstOrNull;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.xl,
              AppSpace.lg,
              AppSpace.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(l10n.inventoryTitle, style: AppType.title),
            ),
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: InventorySearchDelegate(
            controller: _searchController,
            onChanged: (value) => _search.value = value.trim().toLowerCase(),
          ),
        ),
        if (admin)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
                AppSpace.md,
              ),
              child: Consumer(
                builder: (context, ref, _) {
                  final display = ref.watch(inventoryDisplayProvider).value;
                  return ValueListenableBuilder<String>(
                    valueListenable: _search,
                    builder: (context, query, _) {
                      final filter = (
                        search: query,
                        categoryId: _categoryFilterId,
                        lowOnly: _lowOnly,
                      );
                      final value = ref.watch(inventoryValueProvider(filter));
                      return InventoryValueCard(
                        value: value.asData?.value,
                        loading: value.isLoading,
                        unavailable: value.hasError,
                        expanded: display?.expanded ?? true,
                        onToggle: display == null || _savingValueDisplay
                            ? null
                            : () => _setValueExpanded(!display.expanded),
                        onMissingCost: () =>
                            setState(() => _missingCostOnly = true),
                        onRetry: () =>
                            ref.invalidate(inventoryValueProvider(filter)),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.sm,
              AppSpace.lg,
              AppSpace.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        AppFilterChip(
                          label: l10n.inventoryAll,
                          selected: !_lowOnly,
                          solidSelected: true,
                          onSelected: (_) => setState(() => _lowOnly = false),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        AppFilterChip(
                          label: l10n.inventoryLowStock,
                          selected: _lowOnly,
                          solidSelected: true,
                          onSelected: (_) => setState(() => _lowOnly = true),
                        ),
                        if (admin && _missingCostOnly) ...[
                          const SizedBox(width: AppSpace.sm),
                          AppFilterChip(
                            label: l10n.inventoryNoCostPrice,
                            selected: true,
                            solidSelected: true,
                            onSelected: (_) =>
                                setState(() => _missingCostOnly = false),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (admin) ...[
                  const SizedBox(width: AppSpace.xs),
                  AppIconButton(
                    key: const ValueKey('inventory-action-add'),
                    icon: Icons.add_outlined,
                    tooltip: l10n.inventoryAddProduct,
                    filled: true,
                    onPressed: () => context.push('/inventory/add'),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  AppIconButton(
                    key: const ValueKey('inventory-action-more'),
                    icon: Icons.more_horiz,
                    tooltip: l10n.inventoryActions,
                    onPressed: _openActions,
                  ),
                ],
              ],
            ),
          ),
        ),
        products.when(
          skipLoadingOnRefresh: false,
          loading: () => SliverToBoxAdapter(
            child: Padding(
              padding: AppSpace.page,
              child: LoadingSkeleton(label: l10n.inventoryLoading),
            ),
          ),
          error: (_, _) => SliverToBoxAdapter(
            child: Padding(
              padding: AppSpace.page,
              child: ErrorState(
                message: l10n.inventoryCouldNotLoad,
                retry: () => ref.invalidate(inventoryProductsProvider),
              ),
            ),
          ),
          data: (items) => ValueListenableBuilder<String>(
            valueListenable: _search,
            builder: (context, query, _) {
              final visible = filterInventoryProducts(
                items: items,
                query: query,
                admin: admin,
                lowOnly: _lowOnly,
                missingCostOnly: _missingCostOnly,
                categoryId: _categoryFilterId,
                sort: _sort,
              );
              return SliverList.builder(
                itemCount: visible.isEmpty ? 3 : visible.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.lg,
                        AppSpace.xs,
                        AppSpace.lg,
                        AppSpace.xs,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.inventoryProductCount(visible.length),
                          style: AppType.row,
                        ),
                      ),
                    );
                  }
                  if (index == 1) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.lg,
                        AppSpace.xs,
                        AppSpace.lg,
                        AppSpace.md,
                      ),
                      child: InventoryCategoryAndSortRow(
                        selectedCategory: selectedCategory,
                        categoriesState: categoriesState,
                        sort: _sort,
                        onCategory: () =>
                            _chooseCategory(categories, admin: admin),
                        onClearCategory: _clearCategoryFilter,
                        onSort: (sort) => setState(() => _sort = sort),
                        onRetryCategories: () =>
                            ref.invalidate(allProductCategoriesProvider),
                      ),
                    );
                  }
                  if (visible.isEmpty) {
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.lg,
                          AppSpace.md,
                          AppSpace.lg,
                          AppSpace.xl,
                        ),
                        child: InventoryNoProductsState(
                          admin: admin,
                          onAdd: () => context.push('/inventory/add'),
                        ),
                      );
                    }
                    return Padding(
                      padding: AppSpace.page,
                      child: InventoryNoResultsState(onClear: _clearFilters),
                    );
                  }

                  final product = visible[index - 2];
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
                      onOpen: () =>
                          context.push('/inventory/product/${product.id}'),
                      onAddStock: admin
                          ? () => openQuickAddStock(context, ref, product)
                          : null,
                    ),
                  );
                },
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: posPagePadding(context).bottom),
        ),
      ],
    );
  }
}
