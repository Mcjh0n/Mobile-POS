import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_text.dart';
import '../domain/product_category.dart';
import 'inventory_error.dart';

Future<ProductCategory?> showProductCategoryPicker({
  required BuildContext context,
  required List<ProductCategory> categories,
  int? selectedId,
  Future<ProductCategory> Function(String name)? onCreate,
}) => showPosSheet<ProductCategory>(
  context: context,
  builder: (context) => _ProductCategoryPicker(
    categories: categories,
    selectedId: selectedId,
    onCreate: onCreate,
  ),
);

class _ProductCategoryPicker extends StatefulWidget {
  const _ProductCategoryPicker({
    required this.categories,
    required this.selectedId,
    required this.onCreate,
  });

  final List<ProductCategory> categories;
  final int? selectedId;
  final Future<ProductCategory> Function(String name)? onCreate;

  @override
  State<_ProductCategoryPicker> createState() => _ProductCategoryPickerState();
}

class _ProductCategoryPickerState extends State<_ProductCategoryPicker> {
  final _searchController = TextEditingController();
  final ValueNotifier<String> _search = ValueNotifier('');

  @override
  void dispose() {
    _searchController.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.md,
          AppSpace.lg,
          AppSpace.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appText(context).inventorySelectCategoryTitle,
              style: AppType.title,
            ),
            const SizedBox(height: AppSpace.md),
            AppSearchField(
              label: appText(context).inventorySearchCategories,
              controller: _searchController,
              onChanged: (value) => _search.value = value,
            ),
          ],
        ),
      ),
      Flexible(
        child: ValueListenableBuilder<String>(
          valueListenable: _search,
          builder: (context, query, _) {
            final visible = widget.categories
                .where(
                  (category) => category.name.toLowerCase().contains(
                    query.trim().toLowerCase(),
                  ),
                )
                .toList();
            if (visible.isEmpty) {
              return Padding(
                padding: AppSpace.page,
                child: AppCard(
                  child: Column(
                    children: [
                      Icon(Icons.search_off_outlined, size: AppSpace.icon * 2),
                      SizedBox(height: AppSpace.md),
                      Text(
                        appText(context).inventoryNoMatchingCategories,
                        textAlign: TextAlign.center,
                        style: AppType.body,
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final category = visible[index];
                final selected = category.id == widget.selectedId;
                return ListTile(
                  minTileHeight: AppSpace.largeTarget,
                  title: Text(category.name, style: AppType.row),
                  subtitle: category.isActive
                      ? null
                      : Text(
                          appText(context).inventoryCategoryHidden,
                          style: AppType.secondary,
                        ),
                  trailing: selected ? const Icon(Icons.check_outlined) : null,
                  onTap: () => Navigator.of(context).pop(category),
                );
              },
            );
          },
        ),
      ),
      if (widget.onCreate case final onCreate?)
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              PosStyle.inset,
              PosStyle.small,
              PosStyle.inset,
              PosStyle.inset,
            ),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpace.largeTarget),
                shape: const StadiumBorder(),
              ),
              onPressed: () async {
                final category = await _addCategory(context, onCreate);
                if (category != null && context.mounted) {
                  await Future<void>.delayed(PosStyle.transition);
                  if (!context.mounted) return;
                  Navigator.of(context).pop(category);
                }
              },
              icon: const Icon(Icons.add),
              label: Text(appText(context).inventoryAddNewCategory),
            ),
          ),
        ),
    ],
  );

  Future<ProductCategory?> _addCategory(
    BuildContext context,
    Future<ProductCategory> Function(String) onCreate,
  ) async {
    var name = '';
    String? error;
    var busy = false;
    return showPosDialog<ProductCategory>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(appText(context).inventoryAddCategory),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                enabled: !busy,
                maxLength: 30,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: appText(context).inventoryCategoryNameLabel,
                ),
                onChanged: (value) => name = value,
              ),
              if (error case final message?)
                Text(message, style: PosStyle.errorText),
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogContext),
              child: Text(appText(context).inventoryCancel),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setDialogState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final category = await onCreate(name);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, category);
                        }
                      } catch (exception) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          busy = false;
                          error = inventoryErrorText(dialogContext, exception);
                        });
                      }
                    },
              child: Text(appText(context).inventoryAdd),
            ),
          ],
        ),
      ),
    );
  }
}
