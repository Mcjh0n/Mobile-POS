part of 'cashier_screen.dart';

mixin _RegisterProductInput on ConsumerState<CashierScreen>, _RegisterFeedback {
  Map<int, _RegisterLine> get _cart;
  ScrollController get _cartScrollController;
  ({String message, bool added}) _add(Product product);

  Future<bool> _tryAutoAddByBarcode(String barcode) async {
    final product = await ref
        .read(inventoryRepositoryProvider)
        .findCashierBarcode(barcode);
    if (!mounted || product == null) return false;
    final result = _add(product);
    HapticFeedback.lightImpact();
    if (result.added) {
      _showAddedToast(result.message);
    } else {
      _showToast(result.message);
    }
    return result.added;
  }

  bool _addFromSearch(Product product) {
    final result = _add(product);
    if (result.added) {
      HapticFeedback.lightImpact();
      _showAddedToast(result.message);
      // Scroll to top to show newest item
      if (_cartScrollController.hasClients) {
        _cartScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } else {
      _showToast(result.message);
    }
    return result.added;
  }

  void _scan() {
    final l10n = appText(context);
    FocusManager.instance.primaryFocus?.unfocus();
    _showRegisterScanner(
      context,
      shop: ref.read(shopNameProvider).asData?.value ?? defaultShopName,
      admin: ref.read(sessionProvider)?.isAdmin == true,
      onAddProduct: () => context.push('/inventory/add'),
      onBarcode: (barcode) async {
        final product = await ref
            .read(inventoryRepositoryProvider)
            .findCashierBarcode(barcode);
        if (!mounted) {
          return (
            message: l10n.scannerClosed,
            details: null,
            added: false,
            notFound: false,
          );
        }
        if (product == null) {
          return (
            message: l10n.scannerBarcodeNotFound(barcode),
            details: null,
            added: false,
            notFound: true,
          );
        }
        final result = _add(product);
        final available = product.stock - (_cart[product.id]?.quantity ?? 0);
        return (
          message: result.message,
          details: result.added
              ? l10n.scannerAddedDetails(pesos(product.price), available)
              : null,
          added: result.added,
          notFound: false,
        );
      },
    );
  }
}
