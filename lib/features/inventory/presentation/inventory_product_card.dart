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
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 188),
    child: AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('inventory-product-open-${product.id}'),
        onTap: onOpen,
        borderRadius: AppSpace.card,
        child: Padding(
          padding: AppSpace.page,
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
                      icon: Icons.add_outlined,
                      kind: AppButtonKind.secondary,
                      onPressed: onAddStock,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                product.category,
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
                      appText(context).inventoryPrice,
                      style: AppType.secondary,
                    ),
                  ),
                  Text(
                    pesos(product.price),
                    style: AppType.money.copyWith(fontSize: 20),
                    textAlign: TextAlign.end,
                  ),
                ],
              ),
              if (admin && product.cost != null) ...[
                const SizedBox(height: AppSpace.xs),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    appText(context).inventoryCost(pesos(product.cost!)),
                    style: AppType.secondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _stockStatus(Product product, BuildContext context) {
    final l10n = appText(context);
    if (product.stock <= 0) {
      return StatusChip(
        label: l10n.inventoryStockCount(0),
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
