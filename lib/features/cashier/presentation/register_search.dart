part of 'cashier_screen.dart';

class _CashierSearch extends ConsumerStatefulWidget {
  const _CashierSearch({
    required this.cart,
    required this.paying,
    required this.onAdd,
    required this.onBarcodeSubmitted,
    required this.onScan,
  });

  final Map<int, ({Product product, int quantity})> cart;
  final bool paying;
  final bool Function(Product) onAdd;
  final Future<bool> Function(String) onBarcodeSubmitted;
  final VoidCallback onScan;

  @override
  ConsumerState<_CashierSearch> createState() => _CashierSearchState();
}

class _CashierSearchState extends ConsumerState<_CashierSearch> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _link = LayerLink();
  OverlayEntry? _results;
  Timer? _debounce;
  String _query = '';

  @override
  void didUpdateWidget(covariant _CashierSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cart != widget.cart || oldWidget.paying != widget.paying) {
      _results?.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeResults();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() => _query = '');
      _removeResults();
      return;
    }
    _showResults();
    setState(() => _query = '');
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() => _query = query);
      _results?.markNeedsBuild();
    });
  }

  void _showResults() {
    if (_results != null) return;
    _results = OverlayEntry(builder: _buildResultsOverlay);
    Overlay.of(context, rootOverlay: false).insert(_results!);
  }

  void _removeResults() {
    _results?.remove();
    _results?.dispose();
    _results = null;
  }

  void _clear({bool keepFocus = true}) {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _query = '');
    _removeResults();
    if (keepFocus) _focus.requestFocus();
  }

  Widget _buildResultsOverlay(BuildContext context) => Positioned(
    width: MediaQuery.sizeOf(context).width - 2 * PosStyle.inset,
    child: CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      offset: const Offset(0, 4),
      targetAnchor: Alignment.bottomLeft,
      followerAnchor: Alignment.topLeft,
      child: TapRegion(
        onTapOutside: (_) => _clear(keepFocus: false),
        child: RepaintBoundary(
          child: _SearchResultsCard(
            query: _query,
            cart: widget.cart,
            paying: widget.paying,
            onAdd: (product) {
              if (widget.onAdd(product)) _clear();
            },
            isAdmin: ref.read(sessionProvider)?.isAdmin == true,
          ),
        ),
      ),
    ),
  );

  Future<void> _submitBarcode(String value) async {
    if (await widget.onBarcodeSubmitted(value.trim())) _clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PosStyle.inset,
        PosStyle.inset,
        PosStyle.inset,
        PosStyle.small,
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                enabled: !widget.paying,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_outlined),
                  hintText: l10n.searchNameOrBarcode,
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: _clear,
                          tooltip: l10n.searchClear,
                        )
                      : null,
                ),
                onChanged: _changed,
                onSubmitted: _submitBarcode,
              ),
            ),
            const SizedBox(width: PosStyle.small),
            AppIconButton(
              tooltip: l10n.searchScanBarcode,
              onPressed: widget.paying ? null : widget.onScan,
              icon: Icons.qr_code_scanner_outlined,
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResultsCard extends ConsumerWidget {
  const _SearchResultsCard({
    required this.query,
    required this.cart,
    required this.paying,
    required this.onAdd,
    required this.isAdmin,
  });

  final String query;
  final Map<int, ({Product product, int quantity})> cart;
  final bool paying;
  final ValueChanged<Product> onAdd;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = appText(context);
    final search = ref.watch(cashierSearchProvider(query));
    final products = search.asData?.value ?? const <Product>[];

    return Material(
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: AppSpace.card,
      ),
      clipBehavior: Clip.antiAlias,
      color: AppColors.surface,
      child: search.isLoading && query.isNotEmpty
          ? Padding(
              padding: PosStyle.page,
              child: Center(child: Text(l10n.searchSearching)),
            )
          : products.isEmpty
          ? Padding(
              padding: PosStyle.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    search.hasError
                        ? l10n.searchCouldNotFindProducts
                        : l10n.searchNoProductFound,
                    style: PosStyle.subtitle,
                  ),
                  if (isAdmin)
                    TextButton.icon(
                      onPressed: () => context.push('/inventory/add'),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.searchAddProduct),
                    ),
                ],
              ),
            )
          : ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight:
                    ((MediaQuery.sizeOf(context).height -
                                MediaQuery.viewInsetsOf(context).bottom) *
                            .48)
                        .clamp(
                          AppSpace.largeTarget,
                          AppSpace.registerCompactHeight,
                        ),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: min(products.length, 5),
                itemBuilder: (context, index) {
                  final product = products[index];
                  final remaining =
                      product.stock - (cart[product.id]?.quantity ?? 0);
                  final outOfStock = remaining <= 0;
                  final isLow = !outOfStock && product.isLow;

                  return ListTile(
                    key: ValueKey('search-${product.id}'),
                    onTap: outOfStock || paying ? null : () => onAdd(product),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: PosStyle.inset,
                      vertical: PosStyle.small,
                    ),
                    title: Text(
                      product.name,
                      style: PosStyle.cardTitle.copyWith(fontSize: 17),
                    ),
                    subtitle: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: product.barcode.isEmpty
                                ? l10n.searchNoBarcode
                                : product.barcode,
                          ),
                          TextSpan(
                            text: ' · ${pesos(product.price)}',
                            style: PosStyle.inlineMoney,
                          ),
                        ],
                      ),
                      style: PosStyle.subtitle,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StockChip(
                          stock: remaining,
                          isLow: isLow,
                          outOfStock: outOfStock,
                        ),
                        if (!outOfStock && !paying)
                          IconButton(
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                            tooltip: l10n.searchAddProductNamed(product.name),
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => onAdd(product),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({
    required this.stock,
    required this.isLow,
    required this.outOfStock,
  });

  final int stock;
  final bool isLow;
  final bool outOfStock;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    if (outOfStock) {
      return StatusChip(label: l10n.searchOutOfStock, tone: StatusTone.danger);
    }
    if (isLow) {
      return PosChip(
        l10n.searchStockLowCount(stock),
        icon: Icons.warning_amber_outlined,
        tone: PosTone.low,
        uppercase: false,
      );
    }
    return StatusChip(
      label: l10n.searchStockCount(stock),
      tone: StatusTone.success,
    );
  }
}
