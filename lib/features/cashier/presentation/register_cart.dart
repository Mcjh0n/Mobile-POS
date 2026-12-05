part of 'cashier_screen.dart';

typedef _RegisterLine = ({Product product, int quantity});
typedef _RegisterTotals = ({int? subtotal, int? discount, int? total});

class _RegisterCart extends StatelessWidget {
  const _RegisterCart({
    required this.search,
    required this.order,
    required this.cart,
    required this.controller,
    required this.paying,
    required this.totals,
    required this.discountLabel,
    required this.onScan,
    required this.onClear,
    required this.onRemove,
    required this.onSetQuantity,
    required this.onIncrease,
    required this.onEditQuantity,
    required this.onDiscount,
    required this.onRemoveDiscount,
    required this.onPay,
  });

  final Widget search;
  final List<int> order;
  final Map<int, _RegisterLine> cart;
  final ScrollController controller;
  final bool paying;
  final _RegisterTotals totals;
  final String? discountLabel;
  final VoidCallback onScan;
  final VoidCallback onClear;
  final ValueChanged<int> onRemove;
  final void Function(int, int) onSetQuantity;
  final ValueChanged<Product> onIncrease;
  final void Function(int, _RegisterLine) onEditQuantity;
  final VoidCallback onDiscount;
  final VoidCallback onRemoveDiscount;
  final void Function(int total, int discount) onPay;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact =
          MediaQuery.viewInsetsOf(context).bottom > 0 ||
          constraints.maxHeight < AppSpace.registerCompactHeight;
      return Column(
        children: [
          search,
          Expanded(child: cart.isEmpty ? _empty(context) : _list()),
          _RegisterSummary(
            totals: totals,
            compact: compact,
            hasItems: cart.isNotEmpty,
            paying: paying,
            discountLabel: discountLabel,
            onDiscount: onDiscount,
            onRemoveDiscount: onRemoveDiscount,
            onPay: onPay,
          ),
        ],
      );
    },
  );

  Widget _empty(BuildContext context) {
    final l10n = appText(context);
    return Center(
      child: ListView(
        shrinkWrap: true,
        padding: AppSpace.page,
        children: [
          const Icon(
            Icons.shopping_cart_outlined,
            size: AppSpace.xxl,
            color: AppColors.secondary,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            l10n.registerCartEmpty,
            style: AppType.section,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            l10n.registerScanSearch,
            style: AppType.secondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: l10n.registerScanItem,
            kind: AppButtonKind.secondary,
            onPressed: onScan,
          ),
        ],
      ),
    );
  }

  Widget _list() => ListView.builder(
    controller: controller,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.lg,
      vertical: AppSpace.sm,
    ),
    itemCount: order.length + 1,
    itemBuilder: (context, index) {
      final l10n = appText(context);
      if (index == 0) {
        return Row(
          children: [
            Expanded(
              child: Text(
                l10n.registerCartCount(cart.length),
                style: AppType.section,
              ),
            ),
            AppButton(
              label: l10n.registerClear,
              kind: AppButtonKind.text,
              onPressed: paying ? null : onClear,
            ),
          ],
        );
      }
      final id = order[index - 1];
      final line = cart[id];
      if (line == null) return const SizedBox.shrink();
      final maxStock = line.product.stock;
      return Padding(
        key: ValueKey(id),
        padding: const EdgeInsets.only(bottom: AppSpace.md),
        child: Dismissible(
          key: ValueKey('cart-$id'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: AppSpace.lg),
            decoration: const BoxDecoration(
              color: AppColors.dangerSurface,
              borderRadius: AppSpace.card,
            ),
            child: const Icon(Icons.delete_outline, color: AppColors.danger),
          ),
          onDismissed: (_) => onRemove(id),
          child: _CartItemCard(
            product: line.product,
            quantity: line.quantity,
            maxStock: maxStock,
            paying: paying,
            onDecrease: line.quantity > 1
                ? () => onSetQuantity(id, line.quantity - 1)
                : null,
            onIncrease: line.quantity < maxStock
                ? () => onIncrease(line.product)
                : null,
            onQuantityTap: () => onEditQuantity(id, line),
            onRemove: () => onRemove(id),
          ),
        ),
      );
    },
  );
}

class _RegisterSummary extends StatelessWidget {
  const _RegisterSummary({
    required this.totals,
    required this.compact,
    required this.hasItems,
    required this.paying,
    required this.discountLabel,
    required this.onDiscount,
    required this.onRemoveDiscount,
    required this.onPay,
  });

  final _RegisterTotals totals;
  final bool compact;
  final bool hasItems;
  final bool paying;
  final String? discountLabel;
  final VoidCallback onDiscount;
  final VoidCallback onRemoveDiscount;
  final void Function(int total, int discount) onPay;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final total = totals.total;
    final canPay = !paying && hasItems && total != null && total >= 0;
    final reason = paying
        ? l10n.registerSavingSale
        : !hasItems
        ? l10n.registerAddItemToEnable
        : total == null
        ? l10n.registerReviewTotal
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        0,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!compact) ...[
              if (hasItems)
                Align(
                  alignment: Alignment.centerLeft,
                  child: discountLabel != null
                      ? InputChip(
                          label: Text(
                            l10n.registerDiscountLabel(discountLabel!),
                          ),
                          onPressed: paying ? null : onDiscount,
                          deleteIcon: const Icon(
                            Icons.close,
                            size: AppSpace.lg,
                          ),
                          onDeleted: paying ? null : onRemoveDiscount,
                          backgroundColor: AppColors.infoSurface,
                        )
                      : AppButton(
                          label: l10n.registerAddDiscount,
                          icon: Icons.percent_outlined,
                          kind: AppButtonKind.secondary,
                          onPressed: paying ? null : onDiscount,
                        ),
                ),
              if (hasItems) const SizedBox(height: AppSpace.sm),
              if (totals.subtotal case final subtotal?)
                _totalRow(l10n.registerSubtotal, subtotal),
              if ((totals.discount ?? 0) > 0)
                _totalRow(l10n.registerDiscount, -totals.discount!),
              if (total != null)
                _totalRow(l10n.registerTotal, total, prominent: true),
              if (reason != null) Text(reason, style: AppType.secondary),
              const SizedBox(height: AppSpace.sm),
            ],
            AppButton(
              label: total == null
                  ? l10n.registerPay
                  : l10n.registerPayAmount(pesos(total)),
              large: true,
              onPressed: canPay
                  ? () => onPay(total, totals.discount ?? 0)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, int amount, {bool prominent = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: prominent ? AppType.row : AppType.secondary,
              ),
            ),
            if (prominent)
              Flexible(child: MoneyText(amount))
            else
              Flexible(
                child: Text(
                  pesos(amount),
                  style: PosStyle.money,
                  textAlign: TextAlign.end,
                ),
              ),
          ],
        ),
      );
}
