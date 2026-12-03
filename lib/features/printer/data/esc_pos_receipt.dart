import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../../cashier/domain/receipt.dart';

Future<List<int>> receiptBytes(Receipt receipt) async {
  final columns = receiptColumns(receipt.paperWidth);
  final paper = receipt.paperWidth == 80 ? PaperSize.mm80 : PaperSize.mm58;
  final generator = Generator(paper, await CapabilityProfile.load());
  final bytes = <int>[];
  for (var copy = 0; copy < receipt.copies; copy++) {
    bytes.addAll(generator.reset());
    for (final line in receiptPrintLines(receipt, columns: columns)) {
      bytes.addAll(
        _text(
          generator,
          line.text,
          columns: columns,
          center: line.center,
          bold: line.bold,
          doubleHeight: line.doubleHeight,
          preserveSpacing: line.preserveSpacing,
        ),
      );
    }
    if (receipt.showBarcode) {
      bytes.addAll(
        generator.barcode(
          Barcode.code128('{C${receipt.receiptNumber}'.split('')),
          width: 2,
          height: 64,
          align: PosAlign.center,
        ),
      );
    }
    bytes.addAll(generator.feed(3));
  }
  return bytes;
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

Future<List<int>> recoveryCodeBytes(String shopName, String code) async {
  final generator = Generator(PaperSize.mm58, await CapabilityProfile.load());
  return [
    ...generator.reset(),
    ..._text(generator, shopName, center: true, bold: true),
    ...generator.hr(),
    ..._text(generator, 'Admin recovery code', center: true, bold: true),
    ..._text(generator, code, center: true, bold: true, doubleHeight: true),
    ...generator.feed(1),
    ..._text(generator, 'Store this securely.'),
    ..._text(generator, 'Anyone with this code can reset the admin PIN.'),
    ...generator.feed(3),
  ];
}

List<int> _text(
  Generator generator,
  String value, {
  int columns = 32,
  bool center = false,
  bool bold = false,
  bool doubleHeight = false,
  bool preserveSpacing = false,
}) {
  final lines = preserveSpacing ? [value] : wrapReceiptText(value, columns);
  return [
    for (final line in lines)
      ...generator.textEncoded(
        Uint8List.fromList(line.codeUnits),
        styles: PosStyles(
          align: center ? PosAlign.center : PosAlign.left,
          bold: bold,
          height: doubleHeight ? PosTextSize.size2 : PosTextSize.size1,
          codeTable: 'CP437',
        ),
      ),
  ];
}
