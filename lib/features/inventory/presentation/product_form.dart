import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_fields.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';
import 'category_picker_sheet.dart';
import 'product_barcode_scanner.dart';
import 'product_editor_widgets.dart';

class ProductForm extends ConsumerStatefulWidget {
  const ProductForm({super.key, this.product});
  final Product? product;

  @override
  ConsumerState<ProductForm> createState() => ProductFormState();
}

class ProductFormState extends ConsumerState<ProductForm> {
  late final List<TextEditingController> _fields;
  late final List<String> _initialValues;
  int? _initialCategoryId;
  final _reason = TextEditingController();
  String _stockReason = 'Count correction';
  bool _busy = false;
  bool _confirmingExit = false;
  String? _error;
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    final item = widget.product;
    _selectedCategoryId = item?.categoryId;
    _initialCategoryId = item?.categoryId;
    final values = item == null
        ? ['', '', '', '', '', '0', '5']
        : [
            item.name,
            item.barcode,
            item.category,
            pesoInput(item.cost!),
            pesoInput(item.price),
            item.stock.toString(),
            item.lowStockLevel.toString(),
          ];
    _fields = values
        .map((value) => TextEditingController(text: value))
        .toList();
    _initialValues = List.unmodifiable(values);
  }

  bool get _belowCost {
    final cost = double.tryParse(_fields[3].text.trim());
    final price = double.tryParse(_fields[4].text.trim());
    return cost != null && price != null && price < cost;
  }

  bool get _stockChanged =>
      widget.product != null &&
      int.tryParse(_fields[5].text.trim()) != widget.product!.stock;

  bool get _hasChanges {
    return _fields.asMap().entries.any(
          (entry) => entry.value.text.trim() != _initialValues[entry.key],
        ) ||
        _selectedCategoryId != _initialCategoryId;
  }

  @override
  void dispose() {
    for (final field in [..._fields, _reason]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _scan() async {
    final value = await scanProductBarcode(context, ref);
    if (!mounted || value == null) return;
    setState(() {
      _fields[1].text = value;
      _error = null;
    });
  }

  Future<void> _chooseCategory(List<ProductCategory> choices) async {
    final selected = await showProductCategoryPicker(
      context: context,
      categories: choices,
      selectedId: _selectedCategoryId,
      onCreate: (name) => ref.read(categoryRepositoryProvider).create(name),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _selectedCategoryId = selected.id;
      _fields[2].text = selected.name;
    });
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final product = Product.fromFields(
        _fields.map((field) => field.text).toList(),
      );
      if (_selectedCategoryId == null) {
        throw const FormatException('Select a category.');
      }
      final selected = await ref
          .read(categoryRepositoryProvider)
          .findByName(_fields[2].text);
      if (selected == null || selected.id != _selectedCategoryId) {
        throw const FormatException('Select a valid category.');
      }
      final categorizedProduct = Product(
        id: product.id,
        name: product.name,
        barcode: product.barcode,
        category: selected.name,
        categoryId: selected.id,
        cost: product.cost,
        price: product.price,
        stock: product.stock,
        lowStockLevel: product.lowStockLevel,
      );
      final reason = widget.product == null
          ? 'Initial stock'
          : !_stockChanged
          ? ''
          : _stockReason == 'Other'
          ? _reason.text.trim()
          : _stockReason;
      await ref
          .read(inventoryRepositoryProvider)
          .save(categorizedProduct, id: widget.product?.id, reason: reason);
      if (mounted) context.go('/inventory');
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error) {
            FormatException() => error.message,
            InventoryException() => error.message,
            _ => 'Could not save product. Please try again.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (!_hasChanges) {
      context.pop();
      return;
    }
    await _confirmDiscard();
  }

  Future<void> _confirmDiscard() async {
    if (_confirmingExit) return;
    _confirmingExit = true;
    try {
      final discard = await showPosDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Discard unsaved changes?'),
          content: const Text(
            'Your product changes will be lost if you leave this page.',
          ),
          actions: [
            AppButtonColumn(
              children: [
                AppButton(
                  label: 'Discard changes',
                  kind: AppButtonKind.danger,
                  onPressed: () => Navigator.pop(dialogContext, true),
                ),
                AppButton(
                  label: 'Keep editing',
                  kind: AppButtonKind.text,
                  onPressed: () => Navigator.pop(dialogContext, false),
                ),
              ],
            ),
          ],
        ),
      );
      if (discard == true && mounted) context.go('/inventory');
    } finally {
      _confirmingExit = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesState = ref.watch(allProductCategoriesProvider);
    final allCategories =
        categoriesState.asData?.value ?? const <ProductCategory>[];
    final choices = allCategories
        .where(
          (category) => category.isActive || category.id == _selectedCategoryId,
        )
        .toList();
    final selectedCategory = choices
        .where((category) => category.id == _selectedCategoryId)
        .firstOrNull;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hasChanges) unawaited(_confirmDiscard());
      },
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.xl,
              ),
              children: [
                ProductEditorSection(
                  title: 'Basics',
                  children: [
                    ProductEditorInput(
                      label: 'Name',
                      controller: _fields[0],
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    ProductEditorInput(
                      label: 'Barcode',
                      controller: _fields[1],
                      enabled: !_busy,
                      trailing: IconButton(
                        tooltip: 'Scan barcode',
                        onPressed: _busy ? null : _scan,
                        icon: const Icon(Icons.qr_code_scanner_outlined),
                      ),
                      onChanged: _changed,
                    ),
                    ProductEditorCategoryField(
                      selected: selectedCategory,
                      loading: categoriesState.isLoading || _busy,
                      hasError: categoriesState.hasError,
                      onPressed: categoriesState.isLoading || _busy
                          ? null
                          : () => _chooseCategory(choices),
                      onRetry: () =>
                          ref.invalidate(allProductCategoriesProvider),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xl),
                ProductEditorSection(
                  title: 'Pricing',
                  children: [
                    ProductEditorInput(
                      label: 'Cost price',
                      controller: _fields[3],
                      enabled: !_busy,
                      prefixText: 'P ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    ProductEditorInput(
                      label: 'Selling price',
                      controller: _fields[4],
                      enabled: !_busy,
                      prefixText: 'P ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_belowCost)
                      const ProductEditorWarning(
                        message: 'The selling price is below cost. Each sale may lose money.',
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.xl),
                ProductEditorSection(
                  title: 'Stock',
                  children: [
                    ProductEditorInput(
                      label: widget.product == null
                          ? 'Starting stock'
                          : 'Adjust or correct stock',
                      controller: _fields[5],
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      helper: widget.product == null
                          ? 'Enter the quantity on hand.'
                          : 'Any stock change is recorded in stock history.',
                      onChanged: (_) => setState(() {}),
                    ),
                    ProductEditorInput(
                      label: 'Low stock alert at',
                      controller: _fields[6],
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      helper: 'The item is marked low at or below this amount.',
                      onChanged: _changed,
                    ),
                    if (_stockChanged) ...[
                      AppDropdownField<String>(
                        label: 'Reason for stock change',
                        options: const {
                          'Damaged': 'Damaged',
                          'Lost': 'Lost',
                          'Count correction': 'Count correction',
                          'Other': 'Other',
                        },
                        value: _stockReason,
                        onChanged: _busy
                            ? null
                            : (reason) => setState(() => _stockReason = reason),
                      ),
                      if (_stockReason == 'Other')
                        ProductEditorInput(
                          label: 'Reason',
                          controller: _reason,
                          enabled: !_busy,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: _changed,
                        ),
                    ],
                  ],
                ),
                if (_error case final error?) ...[
                  const SizedBox(height: AppSpace.md),
                  Text(
                    error,
                    style: AppType.body.copyWith(color: AppColors.danger),
                  ),
                ],
              ],
            ),
          ),
          ProductEditorSaveBar(
            editing: widget.product != null,
            busy: _busy,
            onSave: _save,
            onCancel: _cancel,
          ),
        ],
      ),
    );
  }

  void _changed(String _) => setState(() {});
}
