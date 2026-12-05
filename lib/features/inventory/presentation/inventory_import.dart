import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_text.dart';

import '../data/excel_inventory.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';
import 'inventory_error.dart';
import 'inventory_action_page.dart';

part 'inventory_import_preview.part.dart';

List<ImportRow> _previewImport((Uint8List, String) request) =>
    previewWorkbook(request.$1, languageCode: request.$2);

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
    final text = appText(context);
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
        setState(() => _error = appText(context).inventoryImportLimit);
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
        if (mounted) {
          setState(() => _error = appText(context).inventoryImportLimit);
        }
        return;
      }
      final rows = await compute(_previewImport, (bytes, text.localeName));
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
        setState(() => _error = appText(context).inventoryImportReadFailed);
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
        SnackBar(
          content: Text(appText(context).inventoryImportRows(products.length)),
        ),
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
    final l10n = appText(context);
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
      title: l10n.inventoryImportTitle,
      child: ListView(
        padding: PosStyle.page,
        children: [
          _ImportProgress(
            step: _fileName == null ? 0 : (_confirmingImport ? 2 : 1),
          ),
          const SizedBox(height: 16),
          Text(l10n.inventoryImportInstructions),
          const SizedBox(height: 8),
          Text(l10n.inventoryRequiredColumns(inventoryColumns.join(', '))),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.folder_open_outlined),
            label: Text(l10n.inventoryChooseExcelFile),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_fileName != null && categoryData == null) ...[
            if (categoriesState.asError != null)
              TextButton.icon(
                onPressed: () => ref.invalidate(allProductCategoriesProvider),
                icon: const Icon(Icons.refresh),
                label: Text(l10n.inventoryCategoryLoadFailed),
              )
            else ...[
              const LinearProgressIndicator(),
              Text(l10n.inventoryLoadingCategoriesForImport),
            ],
          ],
          if (_error case final error?) Text(error, style: PosStyle.errorText),
          if (_fileName case final fileName?) ...[
            const SizedBox(height: 12),
            Text(fileName, style: Theme.of(context).textTheme.titleMedium),
            Text(
              l10n.inventoryImportRowSummary(
                valid.length,
                unknownCategories.length,
                rows.length - valid.length,
              ),
            ),
            if (rows.isEmpty) Text(l10n.inventoryEmptyWorksheet),
            if (unknownCategories.isNotEmpty) ...[
              const SizedBox(height: 12),
              PosSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.inventoryUnknownCategories,
                      style: PosStyle.cardTitle,
                    ),
                    const SizedBox(height: PosStyle.small),
                    Text(unknownCategories.join(', ')),
                    const SizedBox(height: PosStyle.small),
                    Text(l10n.inventoryChooseCategoryImportAction),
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
                          child: Text(l10n.inventoryCreateCategories),
                        ),
                        OutlinedButton(
                          key: const ValueKey('import-categories-to-others'),
                          onPressed: _busy
                              ? null
                              : () => setState(
                                  () => _unknownCategoryPolicy =
                                      UnknownCategoryPolicy.others,
                                ),
                          child: Text(l10n.inventoryPutInOthers),
                        ),
                      ],
                    ),
                    if (_unknownCategoryPolicy case final policy?)
                      Text(
                        policy == UnknownCategoryPolicy.create
                            ? l10n.inventoryNewCategoriesCreated
                            : l10n.inventoryProductsUseOthers,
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
                child: Text(l10n.inventoryReviewImport),
              ),
            if (_confirmingImport) ...[
              const SizedBox(height: 12),
              PosSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.inventoryConfirmImport,
                      style: PosStyle.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.inventoryImportProductSummary(
                        valid.length,
                        rows.length - valid.length,
                      ),
                    ),
                    if (unknownCategories.isNotEmpty)
                      Text(l10n.inventoryImportUnknownCategoriesFollowChoice),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _save(
                              valid,
                              unknownCategoryPolicy: _unknownCategoryPolicy,
                            ),
                      child: Text(l10n.inventoryConfirmAndImport),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _confirmingImport = false),
                      child: Text(l10n.inventoryBackToReview),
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
