import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_fields.dart';
import '../../settings/data/settings_repository.dart';
import '../data/category_repository.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';
import 'category_picker_sheet.dart';
import 'product_barcode_scanner.dart';
import 'product_editor_widgets.dart';
import 'inventory_error.dart';

class ProductForm extends ConsumerStatefulWidget {
  const ProductForm({super.key, this.product});
  final Product? product;

  @override
  ConsumerState<ProductForm> createState() => ProductFormState();
}

class ProductFormState extends ConsumerState<ProductForm> {
  late final List<TextEditingController> _fields;
  late List<String> _initialValues;
  int? _initialCategoryId;
  final _reason = TextEditingController();
  String _stockReason = 'Count correction';
  bool _busy = false;
  bool _confirmingExit = false;
  String? _error;
  int? _selectedCategoryId;
  bool _lowStockTouched = false;
  bool _templateDefaultApplied = false;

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
    final l10n = appText(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final product = Product.fromFields(
        _fields.map((field) => field.text).toList(),
        text: l10n,
      );
      if (_selectedCategoryId == null) {
        throw FormatException(l10n.productSelectCategory);
      }
      final selected = await ref
          .read(categoryRepositoryProvider)
          .findByName(_fields[2].text);
      if (selected == null || selected.id != _selectedCategoryId) {
        throw FormatException(l10n.productSelectValidCategory);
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
            InventoryException() => inventoryErrorText(context, error),
            _ => l10n.productSaveError,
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
          title: Text(appText(context).inventoryDiscardUnsavedTitle),
          content: Text(appText(context).inventoryProductDiscardMessage),
          actions: [
            AppButtonColumn(
              children: [
                AppButton(
                  label: appText(context).inventoryDiscardChanges,
                  kind: AppButtonKind.danger,
                  onPressed: () => Navigator.pop(dialogContext, true),
                ),
                AppButton(
                  label: appText(context).inventoryKeepEditing,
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
    final l10n = appText(context);
    final template = ref.watch(storeTemplateProvider).asData?.value;
    if (widget.product == null &&
        template != null &&
        !_templateDefaultApplied) {
      _templateDefaultApplied = true;
      if (!_lowStockTouched) {
        _fields[6].text = template.defaultLowStockLevel.toString();
        _initialValues = List.unmodifiable(_fields.map((field) => field.text));
      }
    }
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
                  title: l10n.productBasics,
                  children: [
                    ProductEditorInput(
                      label: l10n.productName,
                      controller: _fields[0],
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    ProductEditorInput(
                      label: l10n.productBarcode,
                      controller: _fields[1],
                      enabled: !_busy,
                      trailing: IconButton(
                        tooltip: l10n.scanBarcode,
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
                  title: l10n.productPricing,
                  children: [
                    ProductEditorInput(
                      label: l10n.productCostPrice,
                      controller: _fields[3],
                      enabled: !_busy,
                      prefixText: 'P ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    ProductEditorInput(
                      label: l10n.productSellingPrice,
                      controller: _fields[4],
                      enabled: !_busy,
                      prefixText: 'P ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_belowCost)
                      ProductEditorWarning(
                        message: l10n.productBelowCostWarning,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.xl),
                ProductEditorSection(
                  title: l10n.productStock,
                  children: [
                    ProductEditorInput(
                      label: widget.product == null
                          ? l10n.productStartingStock
                          : l10n.productAdjustStock,
                      controller: _fields[5],
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      helper: widget.product == null
                          ? l10n.productStockOnHandHelper
                          : l10n.productStockHistoryHelper,
                      onChanged: (_) => setState(() {}),
                    ),
                    ProductEditorInput(
                      label: l10n.productLowStockAlert,
                      controller: _fields[6],
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      helper: l10n.productLowStockHelper,
                      onChanged: (_) {
                        _lowStockTouched = true;
                        _changed('');
                      },
                    ),
                    if (_stockChanged) ...[
                      AppDropdownField<String>(
                        label: l10n.productStockReason,
                        options: {
                          'Damaged': l10n.reasonDamaged,
                          'Lost': l10n.reasonLost,
                          'Count correction': l10n.reasonCountCorrection,
                          'Other': l10n.reasonOther,
                        },
                        value: _stockReason,
                        onChanged: _busy
                            ? null
                            : (reason) => setState(() => _stockReason = reason),
                      ),
                      if (_stockReason == 'Other')
                        ProductEditorInput(
                          label: l10n.reason,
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
