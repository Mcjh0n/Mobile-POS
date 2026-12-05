import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../data/category_repository.dart';
import '../domain/product_category.dart';
import 'inventory_error.dart';

part 'category_management_dialogs.part.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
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
            label: Text(l10n.inventoryCategoryLoadFailed),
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
              Text(l10n.inventoryCategories, style: PosStyle.section),
              const SizedBox(height: PosStyle.small),
              Text(
                admin
                    ? l10n.inventoryManageCategoriesAdmin
                    : l10n.inventoryBrowseCategoriesCashier,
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
                      if (context.mounted) {
                        _message(context, l10n.inventoryCategoryAddFailed);
                      }
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: Text(l10n.inventoryAddCategory),
                ),
              ],
              const SizedBox(height: PosStyle.gap),
              if (items.isEmpty)
                PosState(l10n.inventoryNoCategories, Icons.category_outlined)
              else ...[
                Text(l10n.inventoryActiveCategories, style: PosStyle.section),
                const SizedBox(height: PosStyle.small),
                if (active.isEmpty)
                  Text(
                    l10n.inventoryNoActiveCategories,
                    style: PosStyle.subtitle,
                  )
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
                    l10n.inventoryHiddenCategoriesCount(hidden.length),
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
                error: (_, _) => Text(l10n.inventoryMigrationLoadFailed),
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
                PosChip(
                  appText(context).inventoryHiddenCategory,
                  icon: Icons.visibility_off_outlined,
                  tone: PosTone.neutral,
                  uppercase: false,
                ),
            ],
          ),
          Text(
            appText(context).inventoryProductCount(category.productCount),
            style: PosStyle.subtitle,
          ),
          if (admin)
            Wrap(
              spacing: PosStyle.ring,
              children: [
                IconButton(
                  tooltip: appText(context).inventoryMoveCategoryUp,
                  onPressed: first
                      ? null
                      : () => _moveCategory(context, ref, -1),
                  icon: const Icon(Icons.arrow_upward_outlined),
                ),
                IconButton(
                  tooltip: appText(context).inventoryMoveCategoryDown,
                  onPressed: last ? null : () => _moveCategory(context, ref, 1),
                  icon: const Icon(Icons.arrow_downward_outlined),
                ),
                IconButton(
                  tooltip: appText(context).inventoryRenameCategory,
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
                      ? appText(context).inventoryHideCategory
                      : appText(context).inventoryShowCategory,
                  onPressed: () => _toggleVisibility(context, ref),
                  icon: Icon(
                    category.isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
                IconButton(
                  tooltip: appText(context).inventoryDeleteCategory,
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
      if (context.mounted) {
        _message(context, inventoryErrorText(context, error));
      }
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
        title: Text(appText(context).inventoryArchiveCategoryQuestion),
        content: Text(
          appText(context)
              .inventoryArchiveCategoryDescription(category.name, count),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(appText(context).inventoryCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(appText(context).inventoryArchive),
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
