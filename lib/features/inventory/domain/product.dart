class Product {
  const Product({
    this.id,
    required this.name,
    required this.barcode,
    required this.category,
    this.categoryId,
    this.cost,
    required this.price,
    required this.stock,
    required this.lowStockLevel,
  });

  final int? id;
  final String name;
  final String barcode;
  final String category;
  final int? categoryId;
  final int? cost;
  final int price;
  final int stock;
  final int lowStockLevel;

  bool get isLow => stock <= lowStockLevel;

  factory Product.fromFields(List<String> fields) {
    final [name, barcode, category, cost, price, stock, low] = fields
        .map((field) => field.trim())
        .toList();
    if (name.isEmpty || barcode.isEmpty || category.isEmpty) {
      throw const FormatException('Name, barcode and category are required.');
    }

    return Product(
      name: name,
      barcode: barcode,
      category: category,
      cost: centavosFromPesoInput(cost, label: 'Cost'),
      price: centavosFromPesoInput(price, label: 'Selling price'),
      stock: _quantity(stock, 'Stock'),
      lowStockLevel: _quantity(low, 'Low stock level'),
    );
  }
}

int _quantity(String value, String label) {
  final number = int.tryParse(value, radix: 10);
  if (number == null || number < 0 || !RegExp(r'^\d+$').hasMatch(value)) {
    throw FormatException('$label must be a nonnegative whole number.');
  }
  return number;
}

int centavosFromPesoInput(String value, {String label = 'Amount'}) {
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
    throw FormatException(
      '$label must be a peso amount with up to two decimal places.',
    );
  }
  final parts = value.split('.');
  final cents = parts.length == 1 ? '00' : parts[1].padRight(2, '0');
  return _quantity('${parts.first}$cents', label);
}

String pesoInput(int centavos) =>
    '${centavos ~/ 100}.${(centavos % 100).toString().padLeft(2, '0')}';

String pesos(int centavos) {
  final digits = centavos.toString().replaceFirst('-', '').padLeft(3, '0');
  final whole = digits
      .substring(0, digits.length - 2)
      .replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (match) => '${match[0]},');
  return '${centavos < 0 ? '-' : ''}P$whole.${digits.substring(digits.length - 2)}';
}
