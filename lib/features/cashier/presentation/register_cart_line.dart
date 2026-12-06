part of 'cashier_screen.dart';

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.product,
    required this.quantity,
    required this.maxStock,
    required this.paying,
    this.onDecrease,
    this.onIncrease,
    required this.onQuantityTap,
    required this.onRemove,
  });

  final Product product;
  final int quantity;
  final int maxStock;
  final bool paying;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onQuantityTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final lineTotal = product.price * quantity;
    final atMax = quantity >= maxStock;

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.md),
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
              const SizedBox(width: AppSpace.sm),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.cartRemoveItem,
                onPressed: paying ? null : onRemove,
                iconSize: AppSpace.icon,
                constraints: const BoxConstraints.tightFor(
                  width: AppSpace.target,
                  height: AppSpace.target,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            l10n.cartPriceEach(pesos(product.price)),
            style: AppType.secondary,
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: AppSpace.target,
                    height: AppSpace.target,
                    child: IconButton.filledTonal(
                      tooltip: l10n.registerDecreaseQuantity,
                      onPressed: paying ? null : onDecrease,
                      icon: const Icon(Icons.remove),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  InkWell(
                    key: ValueKey('edit-quantity-${product.id}'),
                    borderRadius: PosStyle.cardRadius,
                    onTap: paying ? null : onQuantityTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppSpace.target,
                        minHeight: AppSpace.target,
                      ),
                      child: Center(
                        child: Text('$quantity', style: PosStyle.money),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  SizedBox(
                    width: AppSpace.target,
                    height: AppSpace.target,
                    child: IconButton.filledTonal(
                      tooltip: l10n.registerIncreaseQuantity,
                      onPressed: paying ? null : onIncrease,
                      icon: const Icon(Icons.add),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  pesos(lineTotal),
                  style: PosStyle.money.copyWith(fontSize: 20),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (atMax) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              l10n.cartOnlyStock(maxStock),
              style: PosStyle.errorText.copyWith(fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }
}
