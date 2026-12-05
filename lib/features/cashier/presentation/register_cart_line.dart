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
      padding: const EdgeInsets.symmetric(
        horizontal: PosStyle.inset,
        vertical: PosStyle.gap,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: AppType.row),
                    const SizedBox(height: 2),
                    Text(
                      l10n.cartPriceEach(pesos(product.price)),
                      style: AppType.secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PosStyle.small),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(pesos(lineTotal), style: PosStyle.money),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l10n.cartRemoveItem,
                    onPressed: paying ? null : onRemove,
                    iconSize: 20,
                    constraints: const BoxConstraints.tightFor(
                      width: PosStyle.target,
                      height: 48,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: PosStyle.small),
          Row(
            children: [
              // Stepper
              SizedBox(
                width: PosStyle.target,
                height: PosStyle.target,
                child: IconButton.filledTonal(
                  tooltip: l10n.registerDecreaseQuantity,
                  onPressed: paying ? null : onDecrease,
                  icon: const Icon(Icons.remove),
                ),
              ),
              const SizedBox(width: PosStyle.small),
              InkWell(
                key: ValueKey('edit-quantity-${product.id}'),
                borderRadius: PosStyle.cardRadius,
                onTap: paying ? null : onQuantityTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: PosStyle.target,
                    minHeight: PosStyle.target,
                  ),
                  child: Center(
                    child: Text('$quantity', style: PosStyle.money),
                  ),
                ),
              ),
              const SizedBox(width: PosStyle.small),
              SizedBox(
                width: PosStyle.target,
                height: PosStyle.target,
                child: IconButton.filledTonal(
                  tooltip: l10n.registerIncreaseQuantity,
                  onPressed: paying ? null : onIncrease,
                  icon: const Icon(Icons.add),
                ),
              ),
              if (atMax) ...[
                const SizedBox(width: PosStyle.small),
                Expanded(
                  child: Text(
                    l10n.cartOnlyStock(maxStock),
                    style: PosStyle.errorText.copyWith(fontSize: 14),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
