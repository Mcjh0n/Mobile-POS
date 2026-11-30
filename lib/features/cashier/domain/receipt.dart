typedef CartLine = ({int id, String barcode, int price, int quantity});

typedef ReceiptLine = ({String name, int price, int quantity});

class Receipt {
  const Receipt({
    required this.id,
    required this.createdAt,
    required this.cashier,
    required this.shopName,
    required this.address,
    required this.footer,
    required this.items,
    required this.total,
    required this.discount,
    required this.cash,
  });

  final int id;
  final DateTime createdAt;
  final String cashier;
  final String shopName;
  final String address;
  final String footer;
  final List<ReceiptLine> items;
  final int total;
  final int discount;
  final int cash;

  int get change => cash - total;
}
