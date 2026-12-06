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
import '../../auth/data/authentication.dart';
import '../../settings/data/settings_repository.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product_category.dart';
import '../domain/inventory_filter.dart';
import 'category_picker_sheet.dart';
import 'inventory_actions_sheet.dart';
import 'inventory_error.dart';
import 'inventory_list_widgets.dart';
import 'inventory_product_results.dart';
import 'inventory_stock_filter.dart';
import 'inventory_value_card.dart';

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
  InventoryStockFilter _stockFilter = const InventoryStockFilter.any();
  int _page = 0;
  bool _missingCostOnly = false;
  bool _savingValueDisplay = false;
  bool _exporting = false;
  InventorySort _sort = InventorySort.name;
  Uri? _lastRouteUri;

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
      setState(() {
        _categoryFilterId = selected.id;
        _page = 0;
      });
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
          .exportExcel(
            languageCode: l10n.localeName,
            search: _search.value,
            categoryId: _categoryFilterId,
            stock: _stockFilter,
            sort: _sort,
            missingCostOnly: _missingCostOnly,
          );
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        fileName:
            'inventory_${_stockFileToken()}_${DateTime.now().toIso8601String().substring(0, 10)}.xlsx',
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

  String _stockFileToken() => switch (_stockFilter.mode) {
    InventoryStockMode.any => 'all',
    InventoryStockMode.low => 'low',
    InventoryStockMode.exact => 'stock-${_stockFilter.exact}',
  };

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
      _stockFilter = const InventoryStockFilter.any();
      _missingCostOnly = false;
      _sort = InventorySort.name;
      _page = 0;
    });
    _searchController.clear();
    _search.value = '';
  }

  void _clearCategoryFilter() => setState(() {
    _categoryFilterId = null;
    _page = 0;
  });

  void _setStockFilter(InventoryStockFilter filter) => setState(() {
    _stockFilter = filter;
    _page = 0;
    if (filter.mode != InventoryStockMode.any && _sort == InventorySort.name) {
      _sort = InventorySort.stock;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final currentUri = GoRouter.maybeOf(context)
        ?.routeInformationProvider
        .value
        .uri;
    if (currentUri != null && currentUri != _lastRouteUri) {
      _lastRouteUri = currentUri;
      if (currentUri.queryParameters['stock'] == 'low') {
        _stockFilter = const InventoryStockFilter.low();
        if (_sort == InventorySort.name) _sort = InventorySort.stock;
        _page = 0;
      }
    }
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    ref.watch(sessionProvider);
    ref.listen(sessionProvider, (previous, next) {
      if (previous != null && next == null && mounted) {
        setState(() {
          _categoryFilterId = null;
          _stockFilter = const InventoryStockFilter.any();
          _missingCostOnly = false;
          _sort = InventorySort.name;
          _page = 0;
        });
        _searchController.clear();
        _search.value = '';
      }
    });
    final categoriesState = ref.watch(allProductCategoriesProvider);
    final categories =
        categoriesState.asData?.value ?? const <ProductCategory>[];
    final selectedCategory = categories
        .where((category) => category.id == _categoryFilterId)
        .firstOrNull;

    return CustomScrollView(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: InventorySearchDelegate(
            controller: _searchController,
            extent:
                AppSpace.target +
                AppSpace.sm * 2 +
                (MediaQuery.textScalerOf(context).scale(16) - 16),
            onChanged: (value) {
              _page = 0;
              _search.value = value.trim().toLowerCase();
            },
          ),
        ),
        if (admin)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.sm,
                AppSpace.lg,
                AppSpace.sm,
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
                        lowOnly: _stockFilter.mode == InventoryStockMode.low,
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
                        onMissingCost: () => setState(() {
                          _missingCostOnly = true;
                          _page = 0;
                        }),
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
                          selected: _stockFilter.mode == InventoryStockMode.any,
                          solidSelected: true,
                          onSelected: (_) =>
                              _setStockFilter(const InventoryStockFilter.any()),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        InventoryStockFilterChip(
                          filter: _stockFilter,
                          onSelected: _setStockFilter,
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
        ValueListenableBuilder<String>(
          valueListenable: _search,
          builder: (context, query, _) {
            return InventoryProductResults(
              query: query,
              page: _page,
              categoryId: _categoryFilterId,
              stockFilter: _stockFilter,
              sort: _sort,
              missingCostOnly: _missingCostOnly,
              selectedCategory: selectedCategory,
              categoriesState: categoriesState,
              admin: admin,
              onCategory: () => _chooseCategory(categories, admin: admin),
              onClearCategory: _clearCategoryFilter,
              onRetryCategories: () =>
                  ref.invalidate(allProductCategoriesProvider),
              onSort: (sort) => setState(() {
                _sort = sort;
                _page = 0;
              }),
              onLoadMore: () => setState(() => _page++),
              onClearFilters: _clearFilters,
              onAddProduct: () => context.push('/inventory/add'),
            );
          },
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: posPagePadding(context).bottom),
        ),
      ],
    );
  }
}
