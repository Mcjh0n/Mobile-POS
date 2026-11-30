import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../../cashier/domain/receipt.dart';
import '../../inventory/domain/product.dart';

Future<List<int>> receiptBytes(Receipt receipt) async {
  final generator = Generator(PaperSize.mm58, await CapabilityProfile.load());
  return [
    ...generator.reset(),
    ..._text(generator, receipt.shopName, center: true, bold: true),
    if (receipt.address.isNotEmpty)
      ..._text(generator, receipt.address, center: true),
    ...generator.hr(),
    ..._text(generator, 'Receipt #${receipt.id}'),
    ..._text(generator, receipt.createdAt.toString().substring(0, 19)),
    ..._text(generator, 'Cashier: ${receipt.cashier}'),
    ...generator.hr(),
    for (final item in receipt.items) ...[
      ..._text(generator, item.name),
      ..._text(generator, '${item.quantity} x ${pesos(item.price)}'),
      ..._text(generator, pesos(item.quantity * item.price), right: true),
    ],
    ...generator.hr(),
    if (receipt.discount > 0)
      ..._text(generator, 'Discount: ${pesos(receipt.discount)}'),
    ..._text(generator, 'Total: ${pesos(receipt.total)}', bold: true),
    ..._text(generator, 'Cash: ${pesos(receipt.cash)}'),
    ..._text(generator, 'Change: ${pesos(receipt.change)}'),
    if (receipt.footer.isNotEmpty) ...[
      ...generator.hr(),
      ..._text(generator, receipt.footer, center: true),
    ],
    ...generator.feed(3),
  ];
}

Future<List<int>> testPrintBytes(String shopName) async {
  final generator = Generator(PaperSize.mm58, await CapabilityProfile.load());
  return [
    ...generator.reset(),
    ..._text(generator, shopName, center: true, bold: true),
    ...generator.hr(),
    ..._text(generator, 'Bluetooth test print', center: true),
    ...generator.feed(3),
  ];
}

// Use the printer's CP437 text table for common Filipino characters and
// substitute characters that the default printer font does not support.
List<int> _text(
  Generator generator,
  String value, {
  bool center = false,
  bool right = false,
  bool bold = false,
}) {
  const accents = {'ñ': 164, 'Ñ': 165, 'é': 130, 'É': 144, 'ü': 129, 'Ü': 154};
  final bytes = <int>[];
  for (final line in value.split(RegExp(r'\r\n|\r|\n'))) {
    final characters = line.runes
        .map(
          (rune) => rune >= 32 && rune <= 126
              ? rune
              : accents[String.fromCharCode(rune)] ?? 63,
        )
        .toList();
    for (
      var offset = 0;
      offset < characters.length || offset == 0;
      offset += 32
    ) {
      bytes.addAll(
        generator.textEncoded(
          Uint8List.fromList(characters.skip(offset).take(32).toList()),
          styles: PosStyles(
            align: center
                ? PosAlign.center
                : right
                ? PosAlign.right
                : PosAlign.left,
            bold: bold,
            codeTable: 'CP437',
          ),
        ),
      );
    }
  }
  return bytes;
}
