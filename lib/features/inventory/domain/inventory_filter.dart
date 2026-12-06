enum InventorySort { name, stock, highestStock }

enum InventoryStockMode { any, low, exact }

class InventoryStockFilter {
  const InventoryStockFilter.any()
    : mode = InventoryStockMode.any,
      exact = null;

  const InventoryStockFilter.low()
    : mode = InventoryStockMode.low,
      exact = null;

  const InventoryStockFilter.exact(this.exact)
    : mode = InventoryStockMode.exact;

  final InventoryStockMode mode;
  final int? exact;

  @override
  bool operator ==(Object other) =>
      other is InventoryStockFilter &&
      mode == other.mode &&
      exact == other.exact;

  @override
  int get hashCode => Object.hash(mode, exact);
}
