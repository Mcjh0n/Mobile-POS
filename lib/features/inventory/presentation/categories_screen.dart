import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';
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
        data: (items) {
          final active = items.where((category) => category.isActive).toList();
          final hidden = items.where((category) => !category.isActive).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              PosStyle.inset,
              PosStyle.inset,
              PosStyle.inset,
              PosStyle.roomy,
            ),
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
              if (items.isEmpty)
                const PosState(
                  'No categories yet. Add one to organize products.',
                  Icons.category_outlined,
                )
              else ...[
                const Text('Active categories', style: PosStyle.section),
                const SizedBox(height: PosStyle.small),
                if (active.isEmpty)
                  const Text('No active categories.', style: PosStyle.subtitle)
                else
                  for (final (index, category) in active.indexed)
                    _CategoryRow(
                      category: category,
                      admin: admin,
                      allCategories: items,
                      groupCategories: active,
                      first: index == 0,
                      last: index == active.length - 1,
                    ),
                if (hidden.isNotEmpty) ...[
                  const SizedBox(height: PosStyle.gap),
                  Text(
                    'Hidden categories (${hidden.length})',
                    style: PosStyle.section,
                  ),
                  const SizedBox(height: PosStyle.small),
                  for (final (index, category) in hidden.indexed)
                    _CategoryRow(
                      category: category,
                      admin: admin,
                      allCategories: items,
                      groupCategories: hidden,
                      first: index == 0,
                      last: index == hidden.length - 1,
                    ),
                ],
              ],
              const SizedBox(height: PosStyle.roomy),
              report.when(
                loading: () => const PosSkeleton(),
                error: (_, _) =>
                    const Text('Could not load the migration report.'),
                data: (entries) => _MigrationReport(entries: entries),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryRow extends ConsumerWidget {
  const _CategoryRow({
    required this.category,
    required this.admin,
    required this.allCategories,
    required this.groupCategories,
    required this.first,
    required this.last,
  });

  final ProductCategory category;
  final bool admin;
  final List<ProductCategory> allCategories;
  final List<ProductCategory> groupCategories;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(bottom: PosStyle.small),
    child: AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: PosStyle.gap,
        vertical: PosStyle.small,
      ),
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
                  icon: Icons.visibility_off_outlined,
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
                      : () => _moveCategory(context, ref, -1),
                  icon: const Icon(Icons.arrow_upward_outlined),
                ),
                IconButton(
                  tooltip: 'Move down',
                  onPressed: last ? null : () => _moveCategory(context, ref, 1),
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
                  onPressed: () => _toggleVisibility(context, ref),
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

  Future<void> _moveCategory(
    BuildContext context,
    WidgetRef ref,
    int direction,
  ) async {
    final groupIndex = groupCategories.indexWhere(
      (item) => item.id == category.id,
    );
    final target = groupCategories[groupIndex + direction];
    final currentPosition = allCategories.indexWhere(
      (item) => item.id == category.id,
    );
    final targetPosition = allCategories.indexWhere(
      (item) => item.id == target.id,
    );
    final steps = (currentPosition - targetPosition).abs();
    await _run(context, ref, () async {
      for (var step = 0; step < steps; step++) {
        await ref.read(categoryRepositoryProvider).move(category.id, direction);
      }
    });
  }

  Future<void> _toggleVisibility(BuildContext context, WidgetRef ref) async {
    if (!category.isActive) {
      await _run(
        context,
        ref,
        () => ref.read(categoryRepositoryProvider).setActive(category.id, true),
      );
      return;
    }
    final count = category.productCount;
    final archived = await showPosDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive category?'),
        content: Text(
          'This hides ${category.name} from category choices. '
          'Its $count ${count == 1 ? 'product remains' : 'products remain'} '
          'in inventory with their existing category.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (!context.mounted || archived != true) return;
    await _run(
      context,
      ref,
      () => ref.read(categoryRepositoryProvider).setActive(category.id, false),
    );
  }
}

class _MigrationReport extends StatelessWidget {
  const _MigrationReport({required this.entries});

  final List<CategoryMigrationEntry> entries;

  @override
  Widget build(BuildContext context) => AppCard(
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Name', style: PosStyle.cardTitle),
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 30,
              decoration: const InputDecoration(hintText: 'Category name'),
              onSubmitted: (_) =>
                  Navigator.pop(context, controller.text.trim()),
            ),
          ],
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
