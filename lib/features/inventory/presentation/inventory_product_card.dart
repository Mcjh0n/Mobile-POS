import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/product.dart';

class ProductSummary extends StatelessWidget {
  const ProductSummary({
    super.key,
    required this.product,
    required this.admin,
    this.onOpen,
    this.onAddStock,
  });

  final Product product;
  final bool admin;
  final VoidCallback? onOpen;
  final VoidCallback? onAddStock;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: InkWell(
      key: ValueKey('inventory-product-open-${product.id}'),
      onTap: onOpen,
      borderRadius: AppSpace.card,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.productCardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: AppType.row,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onAddStock != null) ...[
                  const SizedBox(width: AppSpace.sm),
                  AppButton(
                    key: ValueKey('inventory-add-stock-${product.id}'),
                    label: appText(context).inventoryAddStock,
                    kind: AppButtonKind.secondary,
                    onPressed: onAddStock,
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              '${product.category} · ${product.barcode.isNotEmpty ? product.barcode : appText(context).inventoryNoBarcode}',
              style: AppType.secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              children: [
                _stockStatus(product, context),
                AppBadge(
                  label: appText(context)
                      .inventoryMinStock(product.lowStockLevel),
                  foreground: AppColors.secondary,
                  background: AppColors.background,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    pesos(product.price),
                    style: AppType.money.copyWith(fontSize: 20),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (admin && product.cost != null)
                  Text(
                    appText(context).inventoryCost(pesos(product.cost!)),
                    style: AppType.secondary,
                    textAlign: TextAlign.end,
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _stockStatus(Product product, BuildContext context) {
    final l10n = appText(context);
    if (product.stock < 0) {
      return StatusChip(
        label: l10n.inventoryCheckStock,
        tone: StatusTone.warning,
      );
    }
    if (product.stock == 0) {
      return StatusChip(
        label: l10n.inventoryOutOfStock,
        tone: StatusTone.danger,
      );
    }
    if (product.isLow) {
      return StatusChip(
        label: l10n.inventoryStockLowCount(product.stock),
        tone: StatusTone.warning,
      );
    }
    return StatusChip(
      label: l10n.inventoryStockCount(product.stock),
      tone: StatusTone.success,
    );
  }
}
