part of 'receipt_screen.dart';

class ReceiptPreview extends StatelessWidget {
  const ReceiptPreview({super.key, required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) => Material(
    color: PosStyle.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: PosStyle.border),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: PosStyle.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            receipt.shopName,
            textAlign: TextAlign.center,
            style: PosStyle.section,
          ),
          if (receipt.address.isNotEmpty)
            Text(receipt.address, textAlign: TextAlign.center),
          if (receipt.phone.isNotEmpty)
            Text(receipt.phone, textAlign: TextAlign.center),
          if (receipt.tin.isNotEmpty)
            Text(receipt.tin, textAlign: TextAlign.center),
          const Divider(height: PosStyle.roomy),
          if (receipt.duplicate)
            const Text(
              'DUPLICATE COPY',
              textAlign: TextAlign.center,
              style: PosStyle.cardTitle,
            ),
          if (receipt.voided)
            Text(
              'VOID',
              textAlign: TextAlign.center,
              style: PosStyle.errorText,
            ),
          Text('Receipt #${receipt.receiptNumber}'),
          Text(receipt.createdAt.toLocal().toString().substring(0, 19)),
          if (receipt.showCashier) Text('Cashier: ${receipt.cashier}'),
          if (receipt.showCustomer && receipt.customer != null)
            Text('Customer: ${receipt.customer}'),
          if (receipt.vehicle?.isNotEmpty == true)
            Text('Vehicle: ${receipt.vehicle}'),
          const Divider(height: PosStyle.roomy),
          for (final (index, item) in receipt.items.indexed) ...[
            Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.quantity} x ${pesos(item.price)}',
                    style: PosStyle.subtitle,
                  ),
                ),
                Text(pesos(item.quantity * item.price), style: PosStyle.money),
              ],
            ),
            if (receipt.discountText(index) case final text?)
              Padding(
                padding: const EdgeInsets.only(left: PosStyle.inset),
                child: Text(text, style: PosStyle.body),
              ),
          ],
          const Divider(height: PosStyle.roomy),
          for (final line in receiptPrintLines(
            receipt,
            columns: receiptColumns(receipt.paperWidth),
          ).skipWhile((line) => !line.text.startsWith('Subtotal')))
            Text(
              line.text.trim(),
              textAlign: TextAlign.left,
              style: line.bold ? PosStyle.cardTitle : PosStyle.body,
            ),
          if (receipt.showBarcode)
            RepaintBoundary(
              child: SizedBox(
                height: 64,
                child: CustomPaint(
                  painter: _ReceiptBarcodePainter(receipt.receiptNumber),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _ReceiptBarcodePainter extends CustomPainter {
  const _ReceiptBarcodePainter(this.value);

  final String value;

  @override
  void paint(Canvas canvas, Size size) {
    final bars = barcode.Barcode.code128()
        .make(value, width: size.width, height: size.height, drawText: false)
        .whereType<barcode.BarcodeBar>();
    final paint = Paint()..color = PosStyle.ink;
    for (final bar in bars) {
      if (bar.black) {
        canvas.drawRect(
          Rect.fromLTWH(bar.left, bar.top, bar.width, bar.height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ReceiptBarcodePainter oldDelegate) =>
      oldDelegate.value != value;
}

Future<Uint8List> receiptPdf(
  Receipt receipt, {
  PdfPageFormat format = PdfPageFormat.a4,
}) {
  final document = pdf.Document(title: 'Receipt #${receipt.id}');
  document.addPage(
    pdf.MultiPage(
      pageFormat: format,
      build: (_) => [
        for (final line in receiptPrintLines(
          receipt,
          columns: receiptColumns(receipt.paperWidth),
        ))
          pdf.Text(
            line.text,
            textAlign: line.center ? pdf.TextAlign.center : pdf.TextAlign.left,
            style: pdf.TextStyle(
              fontSize: line.doubleHeight ? 16 : 9,
              fontWeight: line.bold
                  ? pdf.FontWeight.bold
                  : pdf.FontWeight.normal,
            ),
          ),
        if (receipt.showBarcode) ...[
          pdf.SizedBox(height: 8),
          pdf.BarcodeWidget(
            data: receipt.receiptNumber,
            barcode: pdf.Barcode.code128(),
            width: 180,
            height: 48,
            drawText: true,
          ),
        ],
      ],
    ),
  );
  return document.save();
}
