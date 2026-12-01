import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../data/category_repository.dart';
import '../domain/product_category.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final categories = ref.watch(allProductCategoriesProvider);
    final report = ref.watch(categoryMigrationReportProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton.icon(
            onPressed: () => ref.invalidate(allProductCategoriesProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Could not load categories. Retry'),
          ),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const Text('Categories', style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            Text(
              admin ? 'Manage the categories used by products.' : 'Product categories are available for browsing and filtering.',
              style: PosStyle.subtitle,
            ),
            if (admin) ...[
              const SizedBox(height: PosStyle.gap),
              FilledButton.icon(
                key: const ValueKey('category-add-button'),
                onPressed: () async {
                  final name = await _categoryNameDialog(context);
                  if (!context.mounted || name == null) return;
                  try {
                    await ref.read(categoryRepositoryProvider).create(name);
                  } catch (error) {
                    if (context.mounted) _message(context, error.toString());
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add category'),
              ),
            ],
            const SizedBox(height: PosStyle.gap),
            for (final (index, category) in items.indexed)
              _CategoryRow(
                category: category,
                admin: admin,
                first: index == 0,
                last: index == items.length - 1,
              ),
            const SizedBox(height: PosStyle.roomy),
            report.when(
              loading: () => const PosSkeleton(),
              error: (_, _) =>
                  const Text('Could not load the migration report.'),
              data: (entries) => _MigrationReport(entries: entries),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends ConsumerWidget {
  const _CategoryRow({
    required this.category,
    required this.admin,
    required this.first,
    required this.last,
  });

  final ProductCategory category;
  final bool admin;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(bottom: PosStyle.small),
    child: PosSurface(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category.name,
                  style: PosStyle.cardTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!category.isActive)
                const PosChip(
                  'Hidden',
                  tone: PosTone.neutral,
                  uppercase: false,
                ),
            ],
          ),
          Text(
            '${category.productCount} ${category.productCount == 1 ? 'product' : 'products'}',
            style: PosStyle.subtitle,
          ),
          if (admin)
            Wrap(
              spacing: PosStyle.ring,
              children: [
                IconButton(
                  tooltip: 'Move up',
                  onPressed: first
                      ? null
                      : () => _run(
                          context,
                          ref,
                          () => ref
                              .read(categoryRepositoryProvider)
                              .move(category.id, -1),
                        ),
                  icon: const Icon(Icons.arrow_upward_outlined),
                ),
                IconButton(
                  tooltip: 'Move down',
                  onPressed: last
                      ? null
                      : () => _run(
                          context,
                          ref,
                          () => ref
                              .read(categoryRepositoryProvider)
                              .move(category.id, 1),
                        ),
                  icon: const Icon(Icons.arrow_downward_outlined),
                ),
                IconButton(
                  tooltip: 'Rename category',
                  onPressed: () async {
                    final name = await _categoryNameDialog(
                      context,
                      initialName: category.name,
                    );
                    if (!context.mounted || name == null) return;
                    await _run(
                      context,
                      ref,
                      () => ref
                          .read(categoryRepositoryProvider)
                          .rename(category.id, name),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: category.isActive
                      ? 'Hide category'
                      : 'Show category',
                  onPressed: () => _run(
                    context,
                    ref,
                    () => ref
                        .read(categoryRepositoryProvider)
                        .setActive(category.id, !category.isActive),
                  ),
                  icon: Icon(
                    category.isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete category',
                  onPressed: () => _run(
                    context,
                    ref,
                    () => ref
                        .read(categoryRepositoryProvider)
                        .delete(category.id),
                  ),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
        ],
      ),
    ),
  );

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (context.mounted) _message(context, error.toString());
    }
  }
}

class _MigrationReport extends StatelessWidget {
  const _MigrationReport({required this.entries});

  final List<CategoryMigrationEntry> entries;

  @override
  Widget build(BuildContext context) => PosSurface(
    padding: EdgeInsets.zero,
    child: ExpansionTile(
      key: const ValueKey('category-migration-report'),
      title: const Text('Category migration report', style: PosStyle.cardTitle),
      subtitle: Text('${entries.length} existing category mappings'),
      children: entries.isEmpty
          ? [
              const Padding(
                padding: PosStyle.page,
                child: Text('No legacy category names needed migration.'),
              ),
            ]
          : [
              for (final entry in entries)
                ListTile(
                  minTileHeight: 56,
                  title: Text(entry.fromName, style: PosStyle.body),
                  subtitle: Text(
                    'Mapped to ${entry.toName} · ${entry.productCount} '
                    '${entry.productCount == 1 ? 'product' : 'products'}',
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
        title: Text(initialName.isEmpty ? 'Add category' : 'Rename category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(labelText: 'Name'),
          onSubmitted: (_) => Navigator.pop(context, controller.text.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(initialName.isEmpty ? 'Add' : 'Save'),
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
