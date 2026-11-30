import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../auth/data/authentication.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _search = '';
  bool _lowOnly = false;
  bool _deleting = false;

  Future<void> _delete(Product product) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Delete "${product.name}" from inventory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(inventoryRepositoryProvider).delete(product.id!);
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final products = ref.watch(inventoryProductsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Inventory',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search name or barcode',
                  prefixIcon: Icon(Icons.search_outlined),
                ),
                onChanged: (value) =>
                    setState(() => _search = value.trim().toLowerCase()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Low stock only'),
                value: _lowOnly,
                onChanged: (value) => setState(() => _lowOnly = value),
              ),
              if (admin)
                Wrap(
                  spacing: 12,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add product'),
                      onPressed: () => context.push('/inventory/add'),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Import Excel'),
                      onPressed: () => context.push('/inventory/import'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Expanded(
          child: products.when(
            skipLoadingOnRefresh: false,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: OutlinedButton(
                onPressed: () => ref.invalidate(inventoryProductsProvider),
                child: const Text('Could not load inventory. Retry'),
              ),
            ),
            data: (items) {
              final filtered = items
                  .where(
                    (item) =>
                        (!_lowOnly || item.isLow) &&
                        (item.name.toLowerCase().contains(_search) ||
                            item.barcode.toLowerCase().contains(_search)),
                  )
                  .toList();
              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    items.isEmpty ? 'No products yet' : 'No matching products',
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  return Card(
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        '${item.category} • ${item.barcode}\n'
                        '${pesos(item.price)} • Stock: ${item.stock}${item.isLow ? ' • LOW' : ''}'
                        '${admin && item.cost != null ? '\nCost: ${pesos(item.cost!)}' : ''}',
                      ),
                      trailing: admin
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit product',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => context.push(
                                    '/inventory/edit/${item.id}',
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete product',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: _deleting
                                      ? null
                                      : () => _delete(item),
                                ),
                              ],
                            )
                          : null,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

void showInventoryError(BuildContext context, Object error) {
  final text = switch (error) {
    InventoryException() => error.message,
    FormatException() => error.message,
    _ => 'Could not complete the action. Please try again.',
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class InventoryActionPage extends ConsumerWidget {
  const InventoryActionPage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(ref.watch(shopNameProvider).asData?.value ?? defaultShopName),
    ),
    body: SafeArea(child: child),
  );
}
