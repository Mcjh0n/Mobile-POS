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
import 'inventory_action_page.dart';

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
  bool _confirmingImport = false;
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
        _confirmingImport = false;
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
      title: 'Import Excel',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ImportProgress(
            step: _fileName == null ? 0 : (_confirmingImport ? 2 : 1),
          ),
          const SizedBox(height: 16),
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
              '${posCount(valid.length, 'valid row')} • '
              '${posCount(unknownCategories.length, 'category warning')} • '
              '${posCount(rows.length - valid.length, 'error row')}',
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
            if (valid.isNotEmpty && !_confirmingImport)
              FilledButton(
                onPressed:
                    _busy ||
                        categoryData == null ||
                        (unknownCategories.isNotEmpty &&
                            _unknownCategoryPolicy == null)
                    ? null
                    : () => setState(() => _confirmingImport = true),
                child: const Text('Review import'),
              ),
            if (_confirmingImport) ...[
              const SizedBox(height: 12),
              PosSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Confirm import', style: PosStyle.cardTitle),
                    const SizedBox(height: 8),
                    Text(
                      '${posCount(valid.length, 'product')} will be added or updated. '
                      '${rows.length - valid.length} invalid rows will be skipped.',
                    ),
                    if (unknownCategories.isNotEmpty)
                      const Text(
                        'Unrecognized categories will follow your choice above.',
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _save(
                              valid,
                              unknownCategoryPolicy: _unknownCategoryPolicy,
                            ),
                      child: const Text('Confirm and import'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _confirmingImport = false),
                      child: const Text('Back to review'),
                    ),
                  ],
                ),
              ),
            ],
            if (rows.isNotEmpty)
              _ImportRowsPreview(rows: rows, existing: existing),
          ],
        ],
      ),
    );
  }
}

class _ImportProgress extends StatelessWidget {
  const _ImportProgress({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Choose file', 'Review rows', 'Confirm import'];
    return PosSurface(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Step ${step + 1} of 3 · ${labels[step]}',
            style: PosStyle.cardTitle,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (step + 1) / labels.length),
          const SizedBox(height: 8),
          Text(labels.join(' · '), style: PosStyle.subtitle),
        ],
      ),
    );
  }
}

class _ImportRowsPreview extends StatelessWidget {
  const _ImportRowsPreview({required this.rows, required this.existing});

  final List<ImportRow> rows;
  final Set<String> existing;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 360,
    child: ListView.separated(
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: PosStyle.small),
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row.product case final product?) {
          return PosSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Row ${row.number} · ${product.name}',
                  style: PosStyle.cardTitle,
                ),
                const SizedBox(height: PosStyle.small),
                Text(
                  '${existing.contains(product.barcode) ? 'Update' : 'Add'} · '
                  '${product.barcode} · ${product.category}',
                  style: PosStyle.subtitle,
                ),
                const SizedBox(height: PosStyle.small),
                Wrap(
                  spacing: PosStyle.small,
                  runSpacing: PosStyle.small,
                  children: [
                    PosLabeledMoney('Price ', pesos(product.price)),
                    PosLabeledMoney('Cost ', pesos(product.cost!)),
                    Text(
                      '${product.stock} in stock · Low stock level ${product.lowStockLevel}',
                      style: PosStyle.subtitle,
                    ),
                  ],
                ),
              ],
            ),
          );
        }
        return PosSurface(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: PosStyle.error),
              const SizedBox(width: PosStyle.small),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Row ${row.number} · Error',
                      style: PosStyle.cardTitle,
                    ),
                    const SizedBox(height: PosStyle.small),
                    Text(row.error!, style: PosStyle.subtitle),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
