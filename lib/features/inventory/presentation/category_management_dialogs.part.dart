part of 'categories_screen.dart';

class _MigrationReport extends StatelessWidget {
  const _MigrationReport({required this.entries});

  final List<CategoryMigrationEntry> entries;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: ExpansionTile(
      key: const ValueKey('category-migration-report'),
      title: Text(
        appText(context).inventoryCategoryMigrationReport,
        style: PosStyle.cardTitle,
      ),
      subtitle: Text(
        appText(context).inventoryCategoryMappingCount(entries.length),
      ),
      children: entries.isEmpty
          ? [
              Padding(
                padding: PosStyle.page,
                child: Text(appText(context).inventoryCategoryMigrationEmpty),
              ),
            ]
          : [
              for (final entry in entries)
                ListTile(
                  minTileHeight: 56,
                  title: Text(entry.fromName, style: PosStyle.body),
                  subtitle: Text(
                    appText(context).inventoryMappedToProducts(
                      entry.toName,
                      entry.productCount,
                    ),
                  ),
                ),
            ],
    ),
  );
}

Future<String?> _categoryNameDialog(
  BuildContext context, {
  String initialName = '',
}) async {
  final controller = TextEditingController(text: initialName);
  try {
    return await showPosDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          initialName.isEmpty
              ? appText(context).inventoryAddCategory
              : appText(context).inventoryRenameCategoryDialog,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              appText(context).inventoryCategoryNameLabel,
              style: PosStyle.cardTitle,
            ),
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 30,
              decoration: InputDecoration(
                hintText: appText(context).inventoryCategoryName,
              ),
              onSubmitted: (_) =>
                  Navigator.pop(context, controller.text.trim()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(appText(context).inventoryCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(
              initialName.isEmpty
                  ? appText(context).inventoryAdd
                  : appText(context).save,
            ),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}

void _message(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
