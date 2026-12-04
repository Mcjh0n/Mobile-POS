import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/inventory_repository.dart';
import 'inventory_action_page.dart';
import 'product_form.dart';

class ProductEditor extends ConsumerWidget {
  const ProductEditor({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => InventoryActionPage(
    title: id == null ? 'Add product' : 'Edit product',
    child: id == null
        ? const ProductForm()
        : ref
              .watch(inventoryProductsProvider)
              .when(
                loading: () => const Padding(
                  padding: AppSpace.page,
                  child: LoadingSkeleton(label: 'Loading product'),
                ),
                error: (_, _) => Padding(
                  padding: AppSpace.page,
                  child: ErrorState(
                    message: 'Could not load product.',
                    retry: () => ref.invalidate(inventoryProductsProvider),
                  ),
                ),
                data: (items) {
                  final product = items
                      .where((item) => item.id == id)
                      .firstOrNull;
                  if (product == null || product.cost == null) {
                    return const Padding(
                      padding: AppSpace.page,
                      child: Text('This product is not available.'),
                    );
                  }
                  return ProductForm(key: ValueKey(id), product: product);
                },
              ),
  );
}
