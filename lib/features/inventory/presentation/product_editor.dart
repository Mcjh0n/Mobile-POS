import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/inventory_repository.dart';
import 'inventory_action_page.dart';
import 'product_form.dart';

class ProductEditor extends ConsumerWidget {
  const ProductEditor({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
    return InventoryActionPage(
      title: id == null
          ? l10n.inventoryAddProductTitle
          : l10n.inventoryEditProductTitle,
      child: id == null
          ? const ProductForm()
          : ref
                .watch(inventoryProductsProvider)
                .when(
                  loading: () => Padding(
                    padding: AppSpace.page,
                    child: LoadingSkeleton(label: l10n.inventoryLoadingProduct),
                  ),
                  error: (_, _) => Padding(
                    padding: AppSpace.page,
                    child: ErrorState(
                      message: l10n.inventoryCouldNotLoadProduct,
                      retry: () => ref.invalidate(inventoryProductsProvider),
                    ),
                  ),
                  data: (items) {
                    final product = items
                        .where((item) => item.id == id)
                        .firstOrNull;
                    if (product == null || product.cost == null) {
                      return Padding(
                        padding: AppSpace.page,
                        child: Text(l10n.inventoryProductUnavailable),
                      );
                    }
                    return ProductForm(key: ValueKey(id), product: product);
                  },
                ),
    );
  }
}
