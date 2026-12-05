export '../../../core/utils/money_format.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/generated/app_localizations_en.dart';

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

  factory Product.fromFields(List<String> fields, {AppLocalizations? text}) {
    text ??= AppLocalizationsEn();
    final [name, barcode, category, cost, price, stock, low] = fields
        .map((field) => field.trim())
        .toList();
    if (name.isEmpty || barcode.isEmpty || category.isEmpty) {
      throw FormatException(text.productRequiredFields);
    }

    return Product(
      name: name,
      barcode: barcode,
      category: category,
      cost: centavosFromPesoInput(
        cost,
        label: text.productCostField,
        text: text,
      ),
      price: centavosFromPesoInput(
        price,
        label: text.productSellingPrice,
        text: text,
      ),
      stock: _quantity(stock, text.inventoryStock, text),
      lowStockLevel: _quantity(low, text.productLowStockLevel, text),
    );
  }
}

int _quantity(String value, String label, AppLocalizations text) {
  final number = int.tryParse(value, radix: 10);
  if (number == null || number < 0 || !RegExp(r'^\d+$').hasMatch(value)) {
    throw FormatException(text.productNonnegativeQuantity(label));
  }
  return number;
}

int centavosFromPesoInput(
  String value, {
  String? label,
  AppLocalizations? text,
}) {
  text ??= AppLocalizationsEn();
  final field = label ?? text.expenseAmount;
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
    throw FormatException(text.productInvalidMoney(field));
  }
  final parts = value.split('.');
  final cents = parts.length == 1 ? '00' : parts[1].padRight(2, '0');
  return _quantity('${parts.first}$cents', field, text);
}

String pesoInput(int centavos) =>
    '${centavos ~/ 100}.${(centavos % 100).toString().padLeft(2, '0')}';
