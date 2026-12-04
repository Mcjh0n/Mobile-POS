part of 'home_screen.dart';

Future<void> showLowStockAlerts(BuildContext context) async {
  final destination = await AppSheet.show<String>(
    context,
    title: null,
    aboveDockedNavigation: true,
    scrollContent: false,
    builder: (_) => const _LowStockAlerts(),
  );
  if (destination != null && context.mounted) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.push(destination);
    });
  }
}

class _LowStockAlerts extends ConsumerWidget {
  const _LowStockAlerts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(inventoryProductsProvider);
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final low =
        products.asData?.value.where((item) => item.isLow).toList() ?? [];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(shop, style: AppType.secondary),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  products.asData == null
                      ? 'Low stock alerts'
                      : 'Low stock alerts (${low.length})',
                  style: AppType.title,
                ),
              ),
            ),
            AppIconButton(
              tooltip: 'Close alerts',
              icon: Icons.close,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Flexible(
          child: products.when(
            skipLoadingOnRefresh: false,
            loading: LoadingSkeleton.new,
            error: (_, _) => ErrorState(
              message: 'Could not load alerts.',
              retry: () => ref.invalidate(inventoryProductsProvider),
            ),
            data: (_) => low.isEmpty
                ? EmptyState(
                    message: 'No low-stock items.',
                    icon: Icons.notifications_none_outlined,
                    actionLabel: 'View inventory',
                    onAction: () => Navigator.pop(context, '/inventory'),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: low.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.md),
                    itemBuilder: (context, index) {
                      final item = low[index];
                      return _LowStockCard(
                        item,
                        onOpen: () => Navigator.pop(
                          context,
                          '/inventory/product/${item.id}',
                        ),
                        onRestock: admin
                            ? () => openQuickAddStock(context, ref, item)
                            : null,
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard(this.item, {this.onOpen, this.onRestock});

  final Product item;
  final VoidCallback? onOpen;
  final VoidCallback? onRestock;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.md,
      vertical: AppSpace.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: AppSpace.target,
          title: Text(item.name, style: AppType.row),
          subtitle: Text(
            '${item.category} • ${item.barcode}',
            style: AppType.secondary,
          ),
          onTap: onOpen,
        ),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusChip(
              label: item.stock == 0
                  ? 'Out of stock'
                  : '${item.stock} in stock · LOW',
              tone: item.stock == 0 ? StatusTone.danger : StatusTone.warning,
            ),
            AppBadge(label: 'Min ${item.lowStockLevel}'),
            if (onRestock != null)
              Tooltip(
                message: 'Add stock',
                child: AppButton(
                  label: '+ Stock',
                  kind: AppButtonKind.text,
                  onPressed: onRestock,
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
