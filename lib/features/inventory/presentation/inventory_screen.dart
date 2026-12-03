import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../auth/data/authentication.dart';
import '../../settings/data/settings_repository.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';
import 'category_picker_sheet.dart';
import 'inventory_error.dart';
import 'inventory_value_card.dart';
import 'quick_add_stock_sheet.dart';

enum _InventorySort {
  name('A-Z'),
  stock('Lowest stock first'),
  price('Highest price');

  const _InventorySort(this.label);
  final String label;
}

enum _InventoryAction { import, export }

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});
  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchController = TextEditingController();
  String _search = '';
  int? _categoryFilterId;
  bool _lowOnly = false;
  bool _missingCostOnly = false;
  bool _savingValueDisplay = false;
  bool _deleting = false;
  bool _exporting = false;
  _InventorySort _sort = _InventorySort.name;

  @override
  void dispose() {
    _searchController.dispose();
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

  Future<void> _remove(Product product) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      final repository = ref.read(inventoryRepositoryProvider);
      final archive = await repository.hasSales(product.id!);
      if (!mounted) return;
      final verb = archive ? 'Archive' : 'Delete';
      final confirmed = await showPosDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text('$verb ${product.name}?'),
          content: const Text(
            'Past sales that include this product are kept in reports.',
          ),
          actions: [
            AppButtonColumn(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: PosStyle.error,
                  ),
                  child: Text(verb),
                ),
              ],
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      if (archive) {
        await repository.archive(product.id!);
      } else {
        await repository.delete(product.id!);
      }
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final bytes = await ref.read(inventoryRepositoryProvider).exportExcel();
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        fileName: 'inventory.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Export inventory',
      );
      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Inventory report saved.')),
        );
      }
    } on InventoryException catch (error) {
      if (mounted) showInventoryError(context, error);
    } catch (_) {
      if (mounted) showInventoryError(context, 'Could not export inventory.');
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

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final products = ref.watch(inventoryProductsProvider);
    final value = admin
        ? ref.watch(
            inventoryValueProvider((
              search: _search,
              categoryId: _categoryFilterId,
              lowOnly: _lowOnly,
            )),
          )
        : null;
    final display = admin ? ref.watch(inventoryDisplayProvider).value : null;
    final categoriesState = ref.watch(allProductCategoriesProvider);
    final categories =
        categoriesState.asData?.value ?? const <ProductCategory>[];
    final selectedCategory = categories
        .where((category) => category.id == _categoryFilterId)
        .firstOrNull;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            PosStyle.inset,
            PosStyle.inset,
            PosStyle.inset,
            PosStyle.gap,
          ),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Inventory', style: PosStyle.greeting),
                  ),
                  if (admin) ...[
                    _inventoryMoreMenu(context),
                    const SizedBox(width: PosStyle.small),
                    PosIconAction(
                      key: const ValueKey('inventory-action-add'),
                      label: 'Add product',
                      icon: Icons.add,
                      filled: true,
                      size: 56,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      onPressed: () => context.push('/inventory/add'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: PosStyle.gap),
              if (admin) ...[
                InventoryValueCard(
                  label: selectedCategory?.name ?? 'All products',
                  value: value?.value,
                  unavailable: value?.hasError ?? false,
                  expanded: display?.expanded ?? true,
                  onToggle: display == null || _savingValueDisplay
                      ? null
                      : () => _setValueExpanded(!display.expanded),
                  onMissingCost: () => setState(() => _missingCostOnly = true),
                ),
                const SizedBox(height: PosStyle.gap),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Search name or barcode',
                        prefixIcon: Icon(Icons.search_outlined),
                      ),
                      onChanged: (value) =>
                          setState(() => _search = value.trim().toLowerCase()),
                    ),
                  ),
                  if (admin) ...[
                    const SizedBox(width: PosStyle.small),
                    PosIconAction(
                      key: const ValueKey('inventory-action-receive'),
                      label: 'Receive stock',
                      icon: Icons.qr_code_scanner_outlined,
                      size: 56,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      outlineColor: PosStyle.border,
                      onPressed: () => context.push('/inventory/receive'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: PosStyle.gap),
              Wrap(
                spacing: PosStyle.small,
                runSpacing: PosStyle.small,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PosFilter(
                    'All',
                    compact: true,
                    selected: !_lowOnly,
                    onTap: () => setState(() => _lowOnly = false),
                  ),
                  PosFilter(
                    'Low stock',
                    compact: true,
                    selected: _lowOnly,
                    onTap: () => setState(() => _lowOnly = true),
                  ),
                  OutlinedButton(
                    key: const ValueKey('inventory-category-filter'),
                    onPressed: categoriesState.isLoading
                        ? null
                        : () => _chooseCategory(categories, admin: admin),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, PosStyle.target),
                      padding: const EdgeInsets.symmetric(
                        horizontal: PosStyle.inset,
                      ),
                      backgroundColor: selectedCategory == null
                          ? PosStyle.white
                          : PosStyle.blueTint,
                      foregroundColor: selectedCategory == null
                          ? PosStyle.ink
                          : PosStyle.blue,
                      side: BorderSide(
                        color: selectedCategory == null
                            ? PosStyle.border
                            : PosStyle.blue,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          selectedCategory == null
                              ? 'Category'
                              : 'Category · 1',
                        ),
                        const SizedBox(width: PosStyle.small),
                        const Icon(Icons.keyboard_arrow_down, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
              if (admin && _missingCostOnly)
                Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: const Text('No cost price'),
                    onDeleted: () => setState(() => _missingCostOnly = false),
                  ),
                ),
              if (selectedCategory != null) ...[
                const SizedBox(height: PosStyle.small),
                Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    key: const ValueKey('inventory-active-category'),
                    label: Text(selectedCategory.name),
                    labelStyle: PosStyle.subtitle.copyWith(
                      color: PosStyle.blue,
                    ),
                    deleteIcon: const Icon(
                      Icons.close,
                      size: 20,
                      color: PosStyle.blue,
                    ),
                    backgroundColor: PosStyle.blueTint,
                    side: BorderSide.none,
                    onDeleted: () => setState(() => _categoryFilterId = null),
                  ),
                ),
              ],
            ],
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            PosStyle.inset,
            0,
            PosStyle.inset,
            posPagePadding(context).bottom,
          ),
          sliver: products.when(
            skipLoadingOnRefresh: false,
            loading: () => const SliverToBoxAdapter(child: PosSkeleton()),
            error: (_, _) => SliverToBoxAdapter(
              child: PosState(
                'Could not load inventory.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(inventoryProductsProvider),
              ),
            ),
            data: (items) {
              final filtered = items
                  .where(
                    (item) =>
                        (!_lowOnly || item.isLow) &&
                        (!admin ||
                            !_missingCostOnly ||
                            (item.stock > 0 && (item.cost ?? 0) == 0)) &&
                        (_categoryFilterId == null ||
                            item.categoryId == _categoryFilterId) &&
                        (item.name.toLowerCase().contains(_search) ||
                            item.barcode.toLowerCase().contains(_search)),
                  )
                  .toList();
              filtered.sort((a, b) {
                final order = switch (_sort) {
                  _InventorySort.name => 0,
                  _InventorySort.stock => a.stock.compareTo(b.stock),
                  _InventorySort.price => b.price.compareTo(a.price),
                };
                return order == 0
                    ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
                    : order;
              });
              return SliverList.builder(
                itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final hasFilters =
                        _categoryFilterId != null ||
                        _lowOnly ||
                        (admin && _missingCostOnly) ||
                        _search.isNotEmpty;
                    return ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: PosStyle.rowHeight,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(posCount(filtered.length, 'product')),
                          ),
                          if (hasFilters)
                            TextButton(
                              key: const ValueKey('inventory-clear-filters'),
                              onPressed: () => setState(() {
                                _categoryFilterId = null;
                                _lowOnly = false;
                                _missingCostOnly = false;
                                _search = '';
                                _searchController.clear();
                              }),
                              child: const Text('Clear all'),
                            ),
                          PopupMenuButton<_InventorySort>(
                            tooltip: 'Sort products',
                            onSelected: (sort) => setState(() => _sort = sort),
                            itemBuilder: (_) => [
                              for (final sort in _InventorySort.values)
                                PopupMenuItem(
                                  value: sort,
                                  child: Text(sort.label),
                                ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: PosStyle.small,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Sort: ${_sort.label}'),
                                  const Icon(Icons.arrow_drop_down),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  if (filtered.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PosState(
                          items.isEmpty ? 'No products yet' : 'No results',
                          Icons.inventory_2_outlined,
                        ),
                        if (items.isEmpty && admin)
                          FilledButton(
                            onPressed: () => context.push('/inventory/add'),
                            child: const Text('Add product'),
                          ),
                      ],
                    );
                  }
                  final item = filtered[index - 1];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: PosStyle.gap),
                    child: ProductSummary(
                      product: item,
                      admin: admin,
                      onEdit: admin
                          ? () => context.push('/inventory/edit/${item.id}')
                          : null,
                      onAddStock: admin
                          ? () => openQuickAddStock(context, ref, item)
                          : null,
                      onRemove: admin && !_deleting
                          ? () => _remove(item)
                          : null,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _inventoryMoreMenu(BuildContext context) => Semantics(
    key: const ValueKey('inventory-action-more'),
    container: true,
    label: 'More inventory actions',
    button: true,
    child: ExcludeSemantics(
      child: Container(
        width: PosStyle.target,
        height: PosStyle.target,
        decoration: BoxDecoration(
          color: PosStyle.white,
          border: Border.all(color: PosStyle.blue),
          shape: BoxShape.circle,
        ),
        child: PopupMenuButton<_InventoryAction>(
          tooltip: 'More inventory actions',
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.more_horiz, color: PosStyle.blue),
          onSelected: (action) {
            if (action == _InventoryAction.import) {
              context.push('/inventory/import');
            } else if (!_exporting) {
              _export();
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _InventoryAction.import,
              child: Row(
                children: [
                  Icon(Icons.upload_file_outlined),
                  SizedBox(width: PosStyle.gap),
                  Text('Import Excel'),
                ],
              ),
            ),
            PopupMenuItem(
              value: _InventoryAction.export,
              child: Row(
                children: [
                  Icon(Icons.file_download_outlined),
                  SizedBox(width: PosStyle.gap),
                  Text('Export Excel'),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ProductSummary extends StatelessWidget {
  const ProductSummary({
    super.key,
    required this.product,
    required this.admin,
    this.onEdit,
    this.onRemove,
    this.onAddStock,
  });
  final Product product;
  final bool admin;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;
  final VoidCallback? onAddStock;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: product.stock == 0 ? 0.55 : 1,
    child: PosSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.name,
                  style: PosStyle.cardTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onEdit != null)
                IconButton(
                  tooltip: 'Edit product',
                  onPressed: onEdit,
                  constraints: const BoxConstraints.tightFor(
                    width: PosStyle.target,
                    height: PosStyle.target,
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
              if (onEdit != null)
                PopupMenuButton<int>(
                  key: ValueKey('inventory-product-more-${product.id}'),
                  tooltip: 'More product actions',
                  enabled: onRemove != null,
                  onSelected: (_) => onRemove?.call(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 0, child: Text('Delete or archive')),
                  ],
                  icon: const Icon(Icons.more_horiz),
                  constraints: const BoxConstraints.tightFor(
                    width: PosStyle.target,
                    height: PosStyle.target,
                  ),
                ),
            ],
          ),
          Text(
            '${product.category} · ${product.barcode.isEmpty ? 'No barcode' : product.barcode}',
            style: PosStyle.subtitle,
          ),
          const SizedBox(height: PosStyle.gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: PosStyle.small,
                  runSpacing: PosStyle.small,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (product.stock == 0)
                      const PosChip(
                        'Out of stock',
                        tone: PosTone.error,
                        uppercase: false,
                      )
                    else if (product.isLow)
                      PosChip(
                        '${product.stock} in stock · LOW',
                        icon: Icons.warning_amber_outlined,
                        tone: PosTone.low,
                        uppercase: false,
                      )
                    else
                      PosChip(
                        '${product.stock} in stock',
                        icon: Icons.check_circle_outline,
                        tone: PosTone.success,
                        uppercase: false,
                      ),
                    PosChip('Min ${product.lowStockLevel}', uppercase: false),
                  ],
                ),
              ),
              const SizedBox(width: PosStyle.small),
              Text(
                pesos(product.price),
                style: PosStyle.productPrice,
                textAlign: TextAlign.end,
              ),
            ],
          ),
          if (admin) ...[
            const Padding(
              padding: EdgeInsets.only(top: PosStyle.gap),
              child: Divider(height: 1, color: PosStyle.border),
            ),
            const SizedBox(height: PosStyle.gap),
            Row(
              children: [
                Expanded(
                  child: product.cost == null
                      ? const SizedBox.shrink()
                      : Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(text: 'Cost '),
                              TextSpan(
                                text: pesos(product.cost!),
                                style: PosStyle.inlineMoney,
                              ),
                            ],
                          ),
                          style: PosStyle.subtitle,
                        ),
                ),
                if (onAddStock != null)
                  OutlinedButton.icon(
                    key: ValueKey('inventory-add-stock-${product.id}'),
                    onPressed: onAddStock,
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Add stock'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, PosStyle.target),
                      foregroundColor: PosStyle.blue,
                      side: const BorderSide(color: PosStyle.blue),
                      shape: const StadiumBorder(),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class ProductDetails extends ConsumerWidget {
  const ProductDetails({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final products = ref.watch(inventoryProductsProvider);
    return InventoryActionPage(
      child: ListView(
        padding: posPagePadding(context, includeBottomNav: false),
        children: [
          ...products.when(
            loading: () => [const PosSkeleton()],
            error: (_, _) => [
              PosState(
                'Could not load product.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(inventoryProductsProvider),
              ),
            ],
            data: (items) {
              final product = items.where((item) => item.id == id).firstOrNull;
              if (product == null) {
                return [
                  const PosState(
                    'Product unavailable.',
                    Icons.inventory_2_outlined,
                  ),
                ];
              }
              return [
                ProductSummary(
                  product: product,
                  admin: admin,
                  onAddStock: admin
                      ? () => openQuickAddStock(context, ref, product)
                      : null,
                ),
                const SizedBox(height: PosStyle.roomy),
                _StockHistory(productId: id),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _StockHistory extends ConsumerWidget {
  const _StockHistory({required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Stock history', style: PosStyle.section),
      const SizedBox(height: PosStyle.gap),
      ref
          .watch(stockHistoryProvider(productId))
          .when(
            loading: () => const PosSkeleton(),
            error: (_, _) => const PosState(
              'Could not load stock history.',
              Icons.error_outline,
            ),
            data: (entries) => entries.isEmpty
                ? const PosState(
                    'No stock changes yet.',
                    Icons.history_outlined,
                  )
                : Column(
                    children: [
                      for (final entry in entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: PosStyle.gap),
                          child: PosSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.quantity > 0 ? '+' : ''}${entry.quantity} ${entry.reason}',
                                  style: PosStyle.cardTitle,
                                ),
                                Text(
                                  '${MaterialLocalizations.of(context).formatShortDate(entry.date)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(entry.date))} · ${entry.user}',
                                  style: PosStyle.subtitle,
                                ),
                                Text(
                                  'Before ${entry.previousStock} · After ${entry.stock}',
                                  style: PosStyle.subtitle,
                                ),
                                if (entry.note.isNotEmpty)
                                  Text(entry.note, style: PosStyle.subtitle),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
    ],
  );
}

class InventoryActionPage extends ConsumerWidget {
  const InventoryActionPage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(ref.watch(shopNameProvider).asData?.value ?? defaultShopName),
    ),
    body: SafeArea(child: child),
  );
}
