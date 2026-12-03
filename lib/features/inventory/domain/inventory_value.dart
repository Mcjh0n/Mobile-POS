const inventoryValueExplanation =
    'Total cost is unit cost × stock on hand. Retail value is regular price × '
    'stock on hand, before promotions or discounts. Potential profit is retail '
    'value minus total cost. Only active products with positive stock count '
    'toward product and unit counts or value. Products with no cost still '
    'count toward retail value. Negative stock is excluded and flagged.';

typedef InventoryValueFilter = ({String search, int? categoryId, bool lowOnly});
const allInventoryValue = (
  search: '',
  categoryId: null as int?,
  lowOnly: false,
);

typedef InventoryCategoryValue = ({
  String name,
  int products,
  int units,
  int cost,
  int retail,
});

class InventoryValue {
  const InventoryValue({
    this.cost = 0,
    this.retail = 0,
    this.products = 0,
    this.units = 0,
    this.missingCost = 0,
    this.negativeStock = 0,
    this.categories = const [],
  });

  final int cost, retail, products, units, missingCost, negativeStock;
  final List<InventoryCategoryValue> categories;
  int get potentialProfit => retail - cost;
}
