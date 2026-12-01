import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/product_category.dart';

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
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final visible = widget.categories
        .where(
          (category) => category.name.toLowerCase().contains(
            _search.trim().toLowerCase(),
          ),
        )
        .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: PosStyle.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select category', style: PosStyle.section),
              const SizedBox(height: PosStyle.gap),
              TextField(
                autofocus: false,
                onChanged: (value) => setState(() => _search = value),
                decoration: const InputDecoration(
                  labelText: 'Search categories',
                  prefixIcon: Icon(Icons.search_outlined),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: visible.isEmpty
              ? const PosState(
                  'No matching categories',
                  Icons.search_off_outlined,
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final category = visible[index];
                    final selected = category.id == widget.selectedId;
                    return ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: ListTile(
                        title: Text(category.name, style: PosStyle.body),
                        subtitle: category.isActive
                            ? null
                            : const Text('Hidden', style: PosStyle.subtitle),
                        trailing: selected
                            ? const Icon(Icons.check, color: PosStyle.blue)
                            : null,
                        onTap: () => Navigator.of(context).pop(category),
                      ),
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
                onPressed: () async {
                  final category = await _addCategory(context, onCreate);
                  if (category != null && context.mounted) {
                    Navigator.of(context).pop(category);
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('+ Add new category'),
              ),
            ),
          ),
      ],
    );
  }

  Future<ProductCategory?> _addCategory(
    BuildContext context,
    Future<ProductCategory> Function(String) onCreate,
  ) async {
    final controller = TextEditingController();
    String? error;
    var busy = false;
    try {
      return await showPosDialog<ProductCategory>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            scrollable: true,
            title: const Text('Add category'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  enabled: !busy,
                  maxLength: 30,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                if (error case final message?)
                  Text(message, style: PosStyle.errorText),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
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
                          final category = await onCreate(controller.text);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, category);
                          }
                        } catch (exception) {
                          setDialogState(() {
                            busy = false;
                            error = exception.toString();
                          });
                        }
                      },
                child: const Text('Add'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }
}
