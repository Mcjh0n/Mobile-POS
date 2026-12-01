import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

import '../data/excel_inventory.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';
import 'inventory_error.dart';
import 'inventory_screen.dart';

class InventoryImport extends ConsumerStatefulWidget {
  const InventoryImport({super.key});

  @override
  ConsumerState<InventoryImport> createState() => _InventoryImportState();
}

class _InventoryImportState extends ConsumerState<InventoryImport> {
  List<ImportRow>? _rows;
  String? _fileName;
  String? _error;
  bool _busy = false;
  UnknownCategoryPolicy? _unknownCategoryPolicy;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (files.isEmpty || !mounted) return;
      final file = files.single;
      final fileLength = await file.length();
      if (fileLength != null && fileLength > maxInventoryImportBytes) {
        setState(() => _error = 'Excel files must be 10 MB or smaller.');
        return;
      }
      setState(() {
        _rows = null;
        _fileName = null;
        _unknownCategoryPolicy = null;
      });
      final bytes = await file.readAsBytes();
      if (bytes.length > maxInventoryImportBytes) {
        throw const FormatException('Excel files must be 10 MB or smaller.');
      }
      final rows = await compute(previewWorkbook, bytes);
      if (mounted) {
        setState(() {
          _fileName = file.name;
          _rows = rows;
          _unknownCategoryPolicy = null;
        });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not read the Excel workbook.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(
    List<Product> products, {
    required UnknownCategoryPolicy? unknownCategoryPolicy,
  }) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(inventoryRepositoryProvider)
          .importProducts(
            products,
            unknownCategoryPolicy: unknownCategoryPolicy,
          );
      ref.invalidate(productCategoriesProvider);
      ref.invalidate(allProductCategoriesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported ${products.length} product rows.')),
      );
      context.go('/inventory');
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows ?? [];
    final valid = rows.map((row) => row.product).whereType<Product>().toList();
    final categoriesState = ref.watch(allProductCategoriesProvider);
    final categoryData = categoriesState.asData?.value;
    final knownCategories = {
      for (final category in categoryData ?? const <ProductCategory>[])
        category.name.trim().toLowerCase(),
    };
    final unknownCategories = categoryData == null
        ? const <String>[]
        : valid
              .map((product) => product.category.trim())
              .where((name) => !knownCategories.contains(name.toLowerCase()))
              .toSet()
              .toList();
    final existing = {
      for (final product
          in ref.watch(inventoryProductsProvider).asData?.value ?? <Product>[])
        product.barcode,
    };
    return InventoryActionPage(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Import Excel',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Use the first worksheet of an .xlsx file. Enter prices in pesos, e.g. 123.50. '
            'Format barcodes as text to preserve leading zeros. Matching barcodes update existing products.',
          ),
          const SizedBox(height: 8),
          Text('Required columns: ${inventoryColumns.join(', ')}'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.folder_open_outlined),
            label: const Text('Choose Excel file'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_fileName != null && categoryData == null) ...[
            if (categoriesState.asError != null)
              TextButton.icon(
                onPressed: () => ref.invalidate(allProductCategoriesProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Could not load categories. Retry'),
              )
            else ...[
              const LinearProgressIndicator(),
              const Text('Loading categories before import…'),
            ],
          ],
          if (_error case final error?) Text(error, style: PosStyle.errorText),
          if (_fileName case final fileName?) ...[
            const SizedBox(height: 12),
            Text(fileName, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${valid.length} valid rows • ${rows.length - valid.length} error rows',
            ),
            if (rows.isEmpty) const Text('This worksheet has no product rows.'),
            if (unknownCategories.isNotEmpty) ...[
              const SizedBox(height: 12),
              PosSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Unknown categories', style: PosStyle.cardTitle),
                    const SizedBox(height: PosStyle.small),
                    Text(unknownCategories.join(', ')),
                    const SizedBox(height: PosStyle.small),
                    const Text('Choose how to import these category names.'),
                    const SizedBox(height: PosStyle.small),
                    Wrap(
                      spacing: PosStyle.small,
                      runSpacing: PosStyle.small,
                      children: [
                        OutlinedButton(
                          key: const ValueKey('import-create-categories'),
                          onPressed: _busy
                              ? null
                              : () => setState(
                                  () => _unknownCategoryPolicy =
                                      UnknownCategoryPolicy.create,
                                ),
                          child: const Text('Create new categories'),
                        ),
                        OutlinedButton(
                          key: const ValueKey('import-categories-to-others'),
                          onPressed: _busy
                              ? null
                              : () => setState(
                                  () => _unknownCategoryPolicy =
                                      UnknownCategoryPolicy.others,
                                ),
                          child: const Text('Put in Others'),
                        ),
                      ],
                    ),
                    if (_unknownCategoryPolicy case final policy?)
                      Text(
                        policy == UnknownCategoryPolicy.create
                            ? 'New categories will be created.'
                            : 'Products will use Others.',
                        style: PosStyle.subtitle,
                      ),
                  ],
                ),
              ),
            ],
            if (valid.isNotEmpty)
              FilledButton(
                onPressed:
                    _busy ||
                        categoryData == null ||
                        (unknownCategories.isNotEmpty &&
                            _unknownCategoryPolicy == null)
                    ? null
                    : () => _save(
                        valid,
                        unknownCategoryPolicy: _unknownCategoryPolicy,
                      ),
                child: const Text('Save valid rows'),
              ),
            for (final row in rows)
              if (row.product case final product?)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Row ${row.number} • ${product.name}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${existing.contains(product.barcode) ? 'Update' : 'Add'} • '
                        '${product.barcode} • ${product.category}',
                      ),
                      Wrap(
                        spacing: PosStyle.small,
                        children: [
                          PosLabeledMoney('Price ', pesos(product.price)),
                          PosLabeledMoney('Cost ', pesos(product.cost!)),
                        ],
                      ),
                      Text(
                        '${product.stock} in stock • Low stock level ${product.lowStockLevel}',
                      ),
                    ],
                  ),
                )
              else
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.error_outline),
                  title: Text('Row ${row.number} • Error'),
                  subtitle: Text(row.error!),
                ),
          ],
        ],
      ),
    );
  }
}
