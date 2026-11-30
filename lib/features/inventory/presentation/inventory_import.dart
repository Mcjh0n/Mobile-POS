import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

import '../data/excel_inventory.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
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
      setState(() {
        _rows = null;
        _fileName = null;
      });
      final file = files.single;
      final rows = await compute(previewWorkbook, await file.readAsBytes());
      if (mounted) {
        setState(() {
          _fileName = file.name;
          _rows = rows;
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

  Future<void> _save(List<Product> products) async {
    setState(() => _busy = true);
    try {
      await ref.read(inventoryRepositoryProvider).importProducts(products);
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
          if (_error case final error?) Text(error, style: PosStyle.errorText),
          if (_fileName case final fileName?) ...[
            const SizedBox(height: 12),
            Text(fileName, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${valid.length} valid rows • ${rows.length - valid.length} error rows',
            ),
            if (rows.isEmpty) const Text('This worksheet has no product rows.'),
            if (valid.isNotEmpty)
              FilledButton(
                onPressed: _busy ? null : () => _save(valid),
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
