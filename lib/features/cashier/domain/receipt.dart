import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' as intl;

import '../../../l10n/generated/app_localizations.dart';
import '../../inventory/domain/product.dart' show pesos;

typedef CartLine = ({int id, String barcode, int price, int quantity});

typedef ReceiptDiscount = ({String description, int amount});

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
    this.itemDiscounts = const {},
    required this.total,
    required this.discount,
    required this.cash,
    this.phone = '',
    this.tin = '',
    this.returnPolicy = '',
    this.customer,
    this.vehicle,
    this.languageCode = 'en',
    this.paymentMethod = 'Cash',
    this.paperWidth = 58,
    this.copies = 1,
    this.showCashier = true,
    this.showCustomer = true,
    this.showBarcode = true,
    this.showDisclaimer = false,
    this.duplicate = false,
    this.voided = false,
  });

  final int id;
  final DateTime createdAt;
  final String cashier;
  final String shopName;
  final String address;
  final String footer;
  final String phone;
  final String tin;
  final String returnPolicy;
  final String? customer;
  final String? vehicle;
  final String languageCode;
  final String paymentMethod;
  final int paperWidth;
  final int copies;
  final bool showCashier;
  final bool showCustomer;
  final bool showBarcode;
  final bool showDisclaimer;
  final bool duplicate;
  final bool voided;
  final Map<int, ReceiptDiscount> itemDiscounts;
  String? discountText(int index) {
    final discount = itemDiscounts[index];
    if (discount == null) return null;
    return '${discount.description}  -${pesos(discount.amount)}';
  }

  final List<ReceiptLine> items;
  final int total;
  final int discount;
  final int cash;

  int get change => cash - total;
  int get quantity => items.fold(0, (sum, item) => sum + item.quantity);
  String get receiptNumber => id.toString().padLeft(6, '0');
  AppLocalizations get text =>
      lookupAppLocalizations(Locale(languageCode == 'fil' ? 'fil' : 'en'));

  Receipt copyWith({bool? duplicate, bool? voided}) => Receipt(
    id: id,
    createdAt: createdAt,
    cashier: cashier,
    shopName: shopName,
    address: address,
    footer: footer,
    phone: phone,
    tin: tin,
    returnPolicy: returnPolicy,
    customer: customer,
    vehicle: vehicle,
    languageCode: languageCode,
    paymentMethod: paymentMethod,
    paperWidth: paperWidth,
    copies: copies,
    showCashier: showCashier,
    showCustomer: showCustomer,
    showBarcode: showBarcode,
    showDisclaimer: showDisclaimer,
    duplicate: duplicate ?? this.duplicate,
    voided: voided ?? this.voided,
    items: items,
    itemDiscounts: itemDiscounts,
    total: total,
    discount: discount,
    cash: cash,
  );

  String encode() => jsonEncode({
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'cashier': cashier,
    'shopName': shopName,
    'address': address,
    'footer': footer,
    'phone': phone,
    'tin': tin,
    'returnPolicy': returnPolicy,
    'customer': customer,
    'vehicle': vehicle,
    'languageCode': languageCode,
    'paymentMethod': paymentMethod,
    'paperWidth': paperWidth,
    'copies': copies,
    'showCashier': showCashier,
    'showCustomer': showCustomer,
    'showBarcode': showBarcode,
    'showDisclaimer': showDisclaimer,
    if (itemDiscounts.isNotEmpty)
      'itemDiscounts': {
        for (final entry in itemDiscounts.entries)
          entry.key.toString(): {
            'description': entry.value.description,
            'amount': entry.value.amount,
          },
      },
    'items': [
      for (final item in items)
        {'name': item.name, 'price': item.price, 'quantity': item.quantity},
    ],
    'total': total,
    'discount': discount,
    'cash': cash,
  });

  factory Receipt.decode(String value) {
    final json = jsonDecode(value) as Map<String, dynamic>;
    return Receipt(
      id: json['id'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      cashier: json['cashier'] as String,
      shopName: json['shopName'] as String,
      address: json['address'] as String,
      footer: json['footer'] as String,
      phone: json['phone'] as String? ?? '',
      tin: json['tin'] as String? ?? '',
      returnPolicy: json['returnPolicy'] as String? ?? '',
      customer: json['customer'] as String?,
      vehicle: json['vehicle'] as String?,
      languageCode: json['languageCode'] as String? ?? 'en',
      paymentMethod: json['paymentMethod'] as String? ?? 'Cash',
      paperWidth: json['paperWidth'] as int? ?? 58,
      copies: json['copies'] as int? ?? 1,
      showCashier: json['showCashier'] as bool? ?? true,
      showCustomer: json['showCustomer'] as bool? ?? true,
      showBarcode: json['showBarcode'] as bool? ?? true,
      showDisclaimer: json['showDisclaimer'] as bool? ?? false,
      itemDiscounts: {
        for (final entry
            in (json['itemDiscounts'] as Map<String, dynamic>? ?? {}).entries)
          int.parse(entry.key): (
            description: entry.value['description'] as String,
            amount: entry.value['amount'] as int,
          ),
      },
      items: [
        for (final item in json['items'] as List<dynamic>)
          (
            name: (item as Map<String, dynamic>)['name'] as String,
            price: item['price'] as int,
            quantity: item['quantity'] as int,
          ),
      ],
      total: json['total'] as int,
      discount: json['discount'] as int,
      cash: json['cash'] as int,
    );
  }
}

class ReceiptPrintLine {
  const ReceiptPrintLine(
    this.text, {
    this.center = false,
    this.bold = false,
    this.doubleHeight = false,
    this.preserveSpacing = false,
  });

  final String text;
  final bool center;
  final bool bold;
  final bool doubleHeight;
  final bool preserveSpacing;
}

int receiptColumns(int paperWidth) => paperWidth == 80 ? 48 : 32;

List<String> wrapReceiptText(String value, int columns, {int? maxLines}) {
  if (columns < 1) throw ArgumentError.value(columns, 'columns');
  final safe = _receiptSafeText(value);
  final words = safe.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final lines = <String>[];
  var current = '';
  for (final word in words) {
    var remaining = word;
    while (remaining.length > columns) {
      if (current.isNotEmpty) {
        lines.add(current);
        current = '';
      }
      lines.add(remaining.substring(0, columns));
      remaining = remaining.substring(columns);
    }
    if (current.isEmpty) {
      current = remaining;
    } else if (current.length + remaining.length + 1 <= columns) {
      current = '$current $remaining';
    } else {
      lines.add(current);
      current = remaining;
    }
    if (maxLines != null && lines.length >= maxLines) return lines;
  }
  if (current.isNotEmpty && (maxLines == null || lines.length < maxLines)) {
    lines.add(current);
  }
  return lines;
}

String receiptDateTime(Receipt receipt) {
  final locale = receipt.languageCode == 'fil' ? 'fil' : 'en_US';
  return intl.DateFormat.yMMMd(locale)
      .add_jm()
      .format(receipt.createdAt.toLocal());
}

List<ReceiptPrintLine> receiptPrintLines(
  Receipt receipt, {
  required int columns,
}) {
  final text = receipt.text;
  final dateTime = receiptDateTime(receipt)
      .replaceAll('\u202f', ' ')
      .replaceAll('\u00a0', ' ');
  final output = <ReceiptPrintLine>[];
  void add(
    String value, {
    bool center = false,
    bool bold = false,
    bool doubleHeight = false,
    int? maxLines,
  }) {
    for (final line in wrapReceiptText(value, columns, maxLines: maxLines)) {
      output.add(
        ReceiptPrintLine(
          line,
          center: center,
          bold: bold,
          doubleHeight: doubleHeight,
        ),
      );
    }
  }

  void rule() => add('-' * columns);
  String pair(String left, String right) {
    final end = _receiptSafeText(right);
    final start = _receiptSafeText(left);
    final maxStart = columns - end.length - 1;
    final clipped = start.length > maxStart
        ? start.substring(0, maxStart.clamp(0, columns))
        : start;
    return '${clipped.padRight(columns - end.length)}$end';
  }

  add(receipt.shopName, center: true, bold: true);
  if (receipt.address.isNotEmpty) add(receipt.address, center: true);
  if (receipt.phone.isNotEmpty) add(receipt.phone, center: true);
  if (receipt.tin.isNotEmpty) add(receipt.tin, center: true);
  rule();
  if (receipt.duplicate) {
    add(text.duplicateCopy, center: true, bold: true);
  }
  if (receipt.voided) add(text.voidReceipt, center: true, bold: true);
  add('${text.receiptNumberLabel} ${receipt.receiptNumber}');
  add(dateTime);
  if (receipt.showCashier) add('${text.receiptCashier} ${receipt.cashier}');
  if (receipt.showCustomer && receipt.customer != null) {
    add('${text.receiptCustomer} ${receipt.customer}');
  }
  if (receipt.vehicle?.isNotEmpty == true) {
    add('${text.receiptNote} ${receipt.vehicle}');
  }
  rule();
  for (final (index, item) in receipt.items.indexed) {
    add(item.name, maxLines: 2);
    output.add(
      ReceiptPrintLine(
        pair(
          '${item.quantity} x ${pesos(item.price)}',
          pesos(item.quantity * item.price),
        ),
      ),
    );
    if (receipt.discountText(index) case final text?) {
      final lines = text.length <= columns - 2
          ? [text]
          : wrapReceiptText(text, columns - 2);
      for (final line in lines) {
        output.add(ReceiptPrintLine('  $line', preserveSpacing: true));
      }
    }
  }
  rule();
  add(pair(text.receiptSubtotal, pesos(receipt.total + receipt.discount)));
  if (receipt.discount > 0) {
    add(pair(text.receiptDiscount, pesos(receipt.discount)));
  }
  add(
    pair(text.receiptTotal, pesos(receipt.total)),
    bold: true,
    doubleHeight: true,
  );
  add(pair(text.receiptCash, pesos(receipt.cash)));
  add(pair(text.receiptChange, pesos(receipt.change)));
  add('${text.receiptPayment} ${receipt.paymentMethod}');
  add(text.receiptSummary(receipt.items.length, receipt.quantity));
  if (receipt.footer.isNotEmpty) {
    rule();
    add(receipt.footer, center: true);
  }
  if (receipt.returnPolicy.isNotEmpty) {
    add(receipt.returnPolicy, center: true);
  }
  if (receipt.showDisclaimer) {
    add(text.receiptDisclaimer, center: true);
  }
  return output;
}

String _receiptSafeText(String value) {
  const replacements = {
    '₱': 'P',
    'ñ': 'n',
    'Ñ': 'N',
    'é': 'e',
    'É': 'E',
    'ü': 'u',
    'Ü': 'U',
    '’': "'",
    '–': '-',
    '—': '-',
    '•': '-',
    '·': '-',
  };
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    if (rune >= 32 && rune <= 126) {
      buffer.write(char);
    } else {
      buffer.write(replacements[char] ?? '?');
    }
  }
  return buffer.toString();
}
